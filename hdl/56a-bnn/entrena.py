"""Entrena las redes binarias del capítulo 56 con MNIST (los datos de 53a) y escribe rtl/.

Red 784-N1-10 binaria del todo: entrada x = +1 si el píxel ≥ 128 y −1 si no; pesos ±1
(signo de un peso real «latente»); capa oculta con normalización por lotes (BN) y signo;
salida = s · Σ h_j w_kj con un factor s > 0 común a las diez clases (no cambia el argmax).
Entrenamiento: entropía cruzada, Adam, estimador directo (STE) para el signo:
    ∂h/∂y ≈ 1[|y| ≤ 1]  y  ∂sign(w)/∂w ≈ 1, con los pesos latentes recortados a [−1, 1].
Tras entrenar, μ y σ de la BN se recalculan con las 60 000 imágenes de entrenamiento
y la BN se pliega en un umbral entero por neurona (modelo.pliega).
Precisión medida con la red en enteros de modelo.red sobre las 10 000 imágenes de prueba.
Escribe resultados.json, red_float.npz y rtl/ (la red de N1 = modelo.N1).
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/56a-bnn/entrena.py
"""
import json
import sys
import time
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
sys.path.append(str(AQUI.parent / "53a-mlp-mnist"))
import mnist  # noqa: E402  (lector y datos de 53a)
import modelo  # noqa: E402

SEMILLA = 50
ANCHOS = [32, 64, 128, 256]
EPOCAS, LOTE, ETA = 20, 100, 0.005
EPS = 1e-4


def signo(v):
    return np.where(v >= 0, 1.0, -1.0).astype(np.float32)


def adelante(xb, W1, g, be, W2, s, stats=None):
    """Paso hacia delante en coma flotante. stats = (μ, σ) fijas, o None (las del lote)."""
    a1 = xb @ signo(W1).T
    if stats is None:
        mu, var = a1.mean(0), a1.var(0)
        sd = np.sqrt(var + EPS)
    else:
        mu, sd = stats
    xh = (a1 - mu) / sd
    y1 = g * xh + be
    h = signo(y1)
    a2 = h @ signo(W2).T
    return a1, xh, sd, y1, h, a2, s * a2


def softmax(z):
    e = np.exp(z - z.max(1, keepdims=True))
    return e / e.sum(1, keepdims=True)


def entrena(Xe, ye, Xt8, yt, n1, rng):
    n0 = Xe.shape[1]
    W1 = rng.uniform(-0.1, 0.1, (n1, n0)).astype(np.float32)
    W2 = rng.uniform(-0.1, 0.1, (10, n1)).astype(np.float32)
    g, be = np.ones(n1, np.float32), np.zeros(n1, np.float32)
    s = np.float32(1.0 / np.sqrt(n1))
    par = [W1, g, be, W2, np.array([s])]
    m = [np.zeros_like(p) for p in par]
    v = [np.zeros_like(p) for p in par]
    b1, b2, paso = 0.9, 0.999, 0
    curva = []
    for ep in range(EPOCAS):
        t0 = time.time()
        eta = ETA * 0.5 * (1 + np.cos(np.pi * ep / EPOCAS))
        signos0 = (signo(W1), signo(W2))
        orden = rng.permutation(len(ye))
        perd = []
        for k in range(0, len(ye), LOTE):
            i = orden[k:k + LOTE]
            xb, y = Xe[i], ye[i]
            n = len(y)
            a1, xh, sd, y1, h, a2, z = adelante(xb, W1, g, be, W2, par[4][0])
            p = softmax(z)
            perd.append(float(-np.mean(np.log(p[np.arange(n), y] + 1e-12))))
            dz = p
            dz[np.arange(n), y] -= 1.0
            dz /= n
            ds = np.sum(dz * a2)
            da2 = dz * par[4][0]
            dW2 = da2.T @ h                          # STE en los pesos: ∂sign(w)/∂w ≈ 1
            dh = da2 @ signo(W2)
            dy1 = dh * (np.abs(y1) <= 1)             # STE del signo: 1[|y| ≤ 1]
            dg, dbe = np.sum(dy1 * xh, 0), dy1.sum(0)
            dxh = dy1 * g
            da1 = (n * dxh - dxh.sum(0) - xh * np.sum(dxh * xh, 0)) / (n * sd)
            dW1 = da1.T @ xb
            grads = [dW1, dg, dbe, dW2, np.array([ds], np.float32)]
            paso += 1
            for j, (pj, gj) in enumerate(zip(par, grads)):
                m[j] = b1 * m[j] + (1 - b1) * gj
                v[j] = b2 * v[j] + (1 - b2) * gj * gj
                mh, vh = m[j] / (1 - b1 ** paso), v[j] / (1 - b2 ** paso)
                pj -= (eta * mh / (np.sqrt(vh) + 1e-8)).astype(np.float32)
            np.clip(W1, -1, 1, out=W1)
            np.clip(W2, -1, 1, out=W2)
            par[4] = np.maximum(par[4], 1e-3)
        cambios = float(np.mean(signo(W1) != signos0[0]))
        red = cierra(Xe, W1, g, be, W2)
        prec = float(np.mean(modelo.red(Xt8, *red)[0] == yt))
        curva.append({"epoca": ep + 1, "perdida": float(np.mean(perd)), "prec_prueba": prec,
                      "cambios_w1": cambios, "segundos": round(time.time() - t0, 2)})
        print(n1, curva[-1], flush=True)
    return (W1, g, be, W2, float(par[4][0])), curva


def cierra(Xe, W1, g, be, W2):
    """μ y σ de la población de entrenamiento y BN plegada en umbrales: red en enteros."""
    a1 = Xe @ signo(W1).T
    mu, sd = a1.mean(0), np.sqrt(a1.var(0) + EPS)
    return modelo.pliega(signo(W1), g, be, mu, sd, signo(W2))


def main():
    rng = np.random.default_rng(SEMILLA)
    Xe8, ye = mnist.cargar("train")
    Xt8, yt = mnist.cargar("test")
    Xe = np.where(Xe8 >= 128, 1.0, -1.0).astype(np.float32)
    Xt = np.where(Xt8 >= 128, 1.0, -1.0).astype(np.float32)
    ye, yt = ye.astype(np.int64), yt.astype(np.int64)
    res = {"semilla": SEMILLA, "epocas": EPOCAS, "lote": LOTE, "eta": ETA, "anchos": ANCHOS,
           "n_entrena": len(ye), "n_prueba": len(yt), "redes": {}}
    guardar = {}
    for n1 in ANCHOS:
        t0 = time.time()
        (W1, g, be, W2, s), curva = entrena(Xe, ye, Xt8, yt, n1, rng)
        a1 = Xe @ signo(W1).T
        mu, sd = a1.mean(0), np.sqrt(a1.var(0) + EPS)
        # precisión en coma flotante con la BN de la población (la referencia del plegado)
        zf = adelante(Xt, W1, g, be, W2, s, stats=(mu, sd))[6]
        red = modelo.pliega(signo(W1), g, be, mu, sd, signo(W2))
        clase, _, z2, h = modelo.red(Xt8, *red)
        hf = adelante(Xt, W1, g, be, W2, s, stats=(mu, sd))[4] > 0
        res["redes"][n1] = {
            "prec": float(np.mean(clase == yt)),
            "prec_float": float(np.mean(np.argmax(zf, 1) == yt)),
            "h_iguales": float(np.mean(hf == h.astype(bool))),
            "gamma_neg": int(np.sum(g < 0)),
            "segundos": round(time.time() - t0, 1), "s": s, "curva": curva}
        guardar[f"W1_{n1}"], guardar[f"W2_{n1}"] = W1, W2
        guardar[f"g_{n1}"], guardar[f"be_{n1}"] = g, be
        guardar[f"mu_{n1}"], guardar[f"sd_{n1}"] = mu, sd
        print("ancho", n1, {k: v for k, v in res["redes"][n1].items() if k != "curva"}, flush=True)
        if n1 == modelo.N1:
            modelo.escribe(*red)
            clase_hw = modelo.inferencia(Xt8)[0]
            res["hw"] = {"N1": n1, "prec": float(np.mean(clase_hw == yt)),
                         "T_min": int(red[1].min()), "T_max": int(red[1].max())}
    np.savez_compressed(AQUI / "red_float.npz", **guardar)
    (AQUI / "resultados.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
