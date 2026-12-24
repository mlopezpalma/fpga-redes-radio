"""Entrena la red 8-16-5 de 60b con rasgos calculados por el modelo bit a bit (DDC de 44a + rasgos).

Datos: bandas de una sola señal (clase, canal 2…14 y SNR de −5 a 20 dB al azar) de banda.py, con semilla 54;
el DDC de 44a sintonizado a su canal y los rasgos de modelo.py. Red densa en NumPy (ReLU, softmax, entropía
cruzada, Adam), entradas tipificadas que luego se pliegan en W1 y b1, y cuantificación a 8 bits con la
requantización por desplazamiento S1 de 53a. Escribe rtl/w1.hex, w2.hex, b1.hex, b2.hex y red.vh
(con modelo.escribe de 53a) y resultados.json; los rasgos quedan en datos/rasgos.npz para las figuras.
Uso: python entrena.py   (unos minutos)
"""
import json
import time

import numpy as np

import banda
import modelo as M

SEMILLA = 54
SNR_PRUEBA = [-5, 0, 5, 10, 15, 20]


def ejemplo(clase, snr, rng):
    j = int(rng.integers(2, banda.CANALES))
    x = banda.banda([(clase, j, snr)], M.muestras_slot(), rng)
    yi, yq = M.DDC.ddc([int(v) for v in x], M.fcw(j))
    return M.rasgos(yi, yq)


def datos(n_por_clase, snrs, rng):
    X, y, s = [], [], []
    for c, nombre in enumerate(M.CLASES):
        for i in range(n_por_clase):
            snr = float(rng.uniform(*snrs)) if isinstance(snrs, tuple) else float(snrs[i % len(snrs)])
            X.append(ejemplo(nombre, snr, rng))
            y.append(c)
            s.append(snr)
    return np.array(X, float), np.array(y), np.array(s)


def entrena(X, y, ocultas=M.N1, epocas=300, lote=64, paso=3e-3, semilla=SEMILLA):
    rng = np.random.default_rng(semilla)
    dims = [X.shape[1], ocultas, len(M.CLASES)]
    W = [rng.standard_normal((a, b)) * np.sqrt(2 / a) for a, b in zip(dims[:-1], dims[1:])]
    b = [np.zeros(d) for d in dims[1:]]
    m = [np.zeros_like(p) for p in W + b]
    v = [np.zeros_like(p) for p in W + b]
    t, hist = 0, []
    for _ in range(epocas):
        orden = rng.permutation(len(X))
        perd = 0.0
        for i in range(0, len(X), lote):
            idx = orden[i:i + lote]
            h1 = np.maximum(X[idx] @ W[0] + b[0], 0)
            z = h1 @ W[1] + b[1]
            z = z - z.max(axis=1, keepdims=True)
            p = np.exp(z) / np.exp(z).sum(axis=1, keepdims=True)
            perd += -np.sum(np.log(p[np.arange(len(idx)), y[idx]] + 1e-12))
            g = p.copy()
            g[np.arange(len(idx)), y[idx]] -= 1
            g /= len(idx)
            gW1 = h1.T @ g
            gb1 = g.sum(axis=0)
            g0 = (g @ W[1].T) * (h1 > 0)
            grads = [X[idx].T @ g0, gW1, g0.sum(axis=0), gb1]
            t += 1
            for k, (prm, gr) in enumerate(zip(W + b, grads)):
                m[k] = 0.9 * m[k] + 0.1 * gr
                v[k] = 0.999 * v[k] + 0.001 * gr ** 2
                prm -= paso * (m[k] / (1 - 0.9 ** t)) / (np.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8)
        hist.append(perd / len(X))
    return W, b, hist


def cuantifica(W, b, mu, sd, Xc):
    """Pliega la tipificación y pasa a enteros: (W1q, b1q, S1, W2q, b2q) para modelo.red de 53a."""
    W1 = (W[0] / sd[:, None]).T                    # (N1, N0) sobre los rasgos crudos 0…255
    b1 = b[0] - (mu / sd) @ W[0]
    s1 = np.max(np.abs(W1)) / 127
    W1q = np.round(W1 / s1).astype(np.int64)
    a1 = Xc.astype(np.int64) @ W1q.T + np.round(b1 / s1).astype(np.int64)
    S1 = max(0, int(np.ceil(np.log2(max(1, np.percentile(a1, 99.9)) / 255))))
    b1q = np.round(b1 / s1).astype(np.int64) + (1 << (S1 - 1) if S1 else 0)
    W2 = W[1].T                                    # (N2, N1)
    s2 = np.max(np.abs(W2)) / 127
    W2q = np.round(W2 / s2).astype(np.int64)
    b2q = np.round(b[1] / (s2 * s1 * 2.0 ** S1)).astype(np.int64)
    return W1q, b1q, S1, W2q, b2q


def main():
    rng = np.random.default_rng(SEMILLA)
    t0 = time.time()
    Xe, ye, se = datos(800, (-5.0, 20.0), rng)
    Xp, yp, sp = datos(240, SNR_PRUEBA, rng)
    print("datos", round(time.time() - t0), "s", flush=True)
    mu, sd = Xe.mean(axis=0), Xe.std(axis=0) + 1e-9
    W, b, hist = entrena((Xe - mu) / sd, ye)
    red = cuantifica(W, b, mu, sd, Xe)
    M.MLP.escribe(*red, rtl=M.RTL, p=M.P)
    (M.RTL / "red_pkg.vhd").unlink(missing_ok=True)      # 60b no tiene versión VHDL
    yh_f = np.argmax(np.maximum(((Xp - mu) / sd) @ W[0] + b[0], 0) @ W[1] + b[1], axis=1)
    yh_q = M.MLP.red(Xp.astype(np.int64), *red)[0]
    por_snr = {}
    for s in SNR_PRUEBA:
        k = sp == s
        cm = np.zeros((len(M.CLASES),) * 2, int)
        for a, c in zip(yp[k], yh_q[k]):
            cm[a, c] += 1
        por_snr[str(s)] = {"float": float(np.mean(yh_f[k] == yp[k])), "entera": float(np.mean(yh_q[k] == yp[k])),
                           "confusion": cm.tolist()}
    res = {"clases": M.CLASES, "capas": [M.N0, M.N1, M.N2], "S1": red[2], "n_entrena": int(len(Xe)),
           "n_prueba_por_snr": int(np.sum(sp == SNR_PRUEBA[0])), "perdida": hist[::10],
           "acierto_float": float(np.mean(yh_f == yp)), "acierto_entera": float(np.mean(yh_q == yp)),
           "por_snr": por_snr, "segundos": round(time.time() - t0, 1)}
    (M.AQUI / "resultados.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n")
    (M.AQUI / "datos").mkdir(exist_ok=True)
    np.savez_compressed(M.AQUI / "datos" / "rasgos.npz", Xe=Xe.astype(np.int16), ye=ye, se=se,
                        Xp=Xp.astype(np.int16), yp=yp, sp=sp)
    print(json.dumps({k: v for k, v in res.items() if k != "perdida"}, ensure_ascii=False)[:1500])


if __name__ == "__main__":
    main()
