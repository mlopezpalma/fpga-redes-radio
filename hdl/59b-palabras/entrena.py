"""Entrena la red de palabras clave de 59b con el espectrograma de 59a, la cuantifica y escribe rtl/.

1. Datos: clips sintéticos de voz.py (seis clases, semilla 53) a 12 kHz, con SNR de 0 a 30 dB; sus
   rasgos son el espectrograma de 59a calculado con su modelo bit a bit (24 × 16 bytes).
2. Red 384-32-6 en coma flotante (x = byte/255, ReLU, softmax, entropía cruzada, Adam), la de 53a.
3. Cuantificación tras el entrenamiento a 8 bits, con las reglas de 53a: pesos simétricos por capa,
   s_x = 1/255 y S1 = 12, el de 53a (el mismo red.vh).
Escribe rtl/w1.hex, b1.hex, w2.hex, b2.hex, red.vh, resultados.json y tb/prueba.npz (los clips de
prueba del banco). Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/59b-palabras/entrena.py
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import modelo  # noqa: E402
import voz  # noqa: E402

_spec = importlib.util.spec_from_file_location("modelo_59a", AQUI.parent / "59a-espectrograma" / "modelo.py")
ESP = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ESP)

SEMILLA = 53
SNR_ENTRENA = np.arange(0, 31, 2)
SNR_PRUEBA = [0, 5, 10, 20, 30]
N_ENTRENA, N_PRUEBA = 900, 150          # clips por clase
EPOCAS, LOTE, PASO = 40, 64, 2e-3


def rasgos(datos):
    X = np.array([ESP.espectrograma(x).reshape(-1) for x, _, _ in datos], np.int64)
    return X, np.array([c for _, c, _ in datos]), np.array([s for _, _, s in datos])


def entrena(X, y, rng):
    dims = [modelo.N0, modelo.N1, modelo.N2]
    W = [rng.standard_normal((b, a)) * np.sqrt(2 / a) for a, b in zip(dims[:-1], dims[1:])]
    b = [np.zeros(d) for d in dims[1:]]
    prm = W + b
    m = [np.zeros_like(p) for p in prm]
    v = [np.zeros_like(p) for p in prm]
    t, hist = 0, []
    for ep in range(EPOCAS):
        orden, perd = rng.permutation(len(y)), 0.0
        for i in range(0, len(y), LOTE):
            idx = orden[i:i + LOTE]
            x0 = X[idx]
            z1 = x0 @ W[0].T + b[0]
            h = np.maximum(z1, 0)
            z2 = h @ W[1].T + b[1]
            p = np.exp(z2 - z2.max(1, keepdims=True))
            p /= p.sum(1, keepdims=True)
            perd += -np.sum(np.log(p[np.arange(len(idx)), y[idx]] + 1e-12))
            d2 = p
            d2[np.arange(len(idx)), y[idx]] -= 1
            d2 /= len(idx)
            d1 = (d2 @ W[1]) * (z1 > 0)
            g = [d1.T @ x0, d2.T @ h, d1.sum(0), d2.sum(0)]
            t += 1
            for j, (pj, gj) in enumerate(zip(prm, g)):
                m[j] = 0.9 * m[j] + 0.1 * gj
                v[j] = 0.999 * v[j] + 0.001 * gj ** 2
                pj -= PASO * (m[j] / (1 - 0.9 ** t)) / (np.sqrt(v[j] / (1 - 0.999 ** t)) + 1e-8)
        hist.append(perd / len(y))
    return W[0], b[0], W[1], b[1], hist


def a_enteros(W1, b1, W2, b2):
    s1, s2, sx = np.max(np.abs(W1)) / 127, np.max(np.abs(W2)) / 127, 1 / 255
    sh = s1 * sx * 2.0 ** modelo.S1
    W1q = np.clip(np.round(W1 / s1), -127, 127).astype(np.int64)
    W2q = np.clip(np.round(W2 / s2), -127, 127).astype(np.int64)
    b1q = np.round(b1 / (s1 * sx)).astype(np.int64) + (1 << (modelo.S1 - 1))
    b2q = np.round(b2 / (s2 * sh)).astype(np.int64)
    return W1q, b1q, modelo.S1, W2q, b2q, {"s_w1": s1, "s_w2": s2, "s_h": sh}


def main():
    rng = np.random.default_rng(SEMILLA)
    t0 = time.time()
    Xe, ye, _ = rasgos(voz.conjunto(N_ENTRENA, SNR_ENTRENA, rng))
    t_datos = time.time() - t0
    W1, b1, W2, b2, hist = entrena(Xe / 255.0, ye, rng)
    W1q, b1q, S1, W2q, b2q, esc = a_enteros(W1, b1, W2, b2)
    modelo.escribe(W1q, b1q, W2q, b2q)
    res = {"clases": voz.CLASES, "n_entrena": int(len(ye)), "epocas": EPOCAS, "perdida": hist,
           "parametros": int(W1.size + b1.size + W2.size + b2.size), "escalas": esc,
           "segundos_datos": round(t_datos, 1), "segundos": round(time.time() - t0, 1), "por_snr": {}}
    banco_X, banco_y, banco_s = [], [], []
    for snr in SNR_PRUEBA:
        Xp, yp, _ = rasgos(voz.conjunto(N_PRUEBA, [snr], rng))
        zf = np.maximum(Xp / 255.0 @ W1.T + b1, 0) @ W2.T + b2
        cf = np.argmax(zf, 1)
        ci, _, _, h = modelo.red(Xp, W1q, b1q, S1, W2q, b2q)
        conf = np.zeros((len(voz.CLASES),) * 2, int)
        for a, c in zip(yp, ci):
            conf[a, c] += 1
        res["por_snr"][str(snr)] = {"float": float(np.mean(cf == yp)), "entera": float(np.mean(ci == yp)),
                                    "coinciden": float(np.mean(cf == ci)), "confusion": conf.tolist(),
                                    "h_saturada": float(np.mean(h == 255)), "n": int(len(yp))}
        if snr in (0, 10, 30):                       # 20 por clase y SNR para el banco
            for c in range(len(voz.CLASES)):
                i = np.where(yp == c)[0][:20]
                banco_X.append(Xp[i]), banco_y.append(yp[i]), banco_s.append(np.full(len(i), snr))
        print(snr, res["por_snr"][str(snr)]["float"], res["por_snr"][str(snr)]["entera"], flush=True)
    np.savez_compressed(AQUI / "tb" / "prueba.npz", X=np.concatenate(banco_X), y=np.concatenate(banco_y),
                        snr=np.concatenate(banco_s))
    # un clip de cada clase a 20 dB para las figuras
    ejemplo = {voz.CLASES[c]: voz.clip(voz.CLASES[c], 20.0, np.random.default_rng(530 + c)).tolist()
               for c in range(len(voz.CLASES))}
    res["ejemplos"] = ejemplo
    (AQUI / "resultados.json").write_text(json.dumps(res, ensure_ascii=False) + "\n")
    print("listo en", round(time.time() - t0, 1), "s")


if __name__ == "__main__":
    main()
