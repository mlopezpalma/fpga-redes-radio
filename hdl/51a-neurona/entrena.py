"""Entrena la red real del capítulo 51 y la cuantifica a 8 bits para 51a-neurona.

Datos: los dígitos manuscritos de 8 × 8 píxeles (0 a 16) de scikit-learn, copia del
conjunto «Optical Recognition of Handwritten Digits» de la UCI (Alpaydin y Kaynak,
1998; licencia CC BY 4.0). Se guardan en datos/digitos.npz para que calculos/ y
figuras/ no dependan de scikit-learn.

Red: 64 entradas (píxel/16), 32 neuronas ocultas con ReLU y 10 salidas; Adam con
semilla 46. Cuantificación de la capa oculta (la que hace 51a):
    x: sin signo de 8 bits, s_x = 1/255, z = 0
    w: con signo de 8 bits, simétrica: s_w = max|W1|/127, z = 0
    b: entero en la escala del acumulador, s_b = s_w·s_x
    h: sin signo de 8 bits, s_h = max(h)/255 en el entrenamiento
    M = s_w·s_x/s_h = m0·2^-desp (modelo.multiplicador)
Salida: red.json (pesos reales, enteros y escalas).
Uso: ~/.venvs/fpga/bin/python hdl/51a-neurona/entrena.py   (necesita scikit-learn)
"""
import json
from pathlib import Path

import numpy as np

import modelo

AQUI = Path(__file__).resolve().parent
SEMILLA = 46


def datos():
    f = AQUI / "datos" / "digitos.npz"
    if not f.exists():
        from sklearn.datasets import load_digits
        d = load_digits()
        f.parent.mkdir(exist_ok=True)
        np.savez_compressed(f, X=d.data.astype(np.uint8), y=d.target.astype(np.uint8))
    d = np.load(f)
    rng = np.random.default_rng(SEMILLA)
    orden = rng.permutation(len(d["y"]))
    X, y = d["X"][orden].astype(float) / 16.0, d["y"][orden].astype(int)
    return X[:1200], y[:1200], X[1200:], y[1200:]


def entrena(X, y, ocultas=32, epocas=400):
    rng = np.random.default_rng(SEMILLA)
    W1 = rng.normal(0, np.sqrt(2 / 64), (ocultas, 64))
    b1 = np.zeros(ocultas)
    W2 = rng.normal(0, np.sqrt(2 / ocultas), (10, ocultas))
    b2 = np.zeros(10)
    par = [W1, b1, W2, b2]
    m = [np.zeros_like(p) for p in par]
    v = [np.zeros_like(p) for p in par]
    Y = np.eye(10)[y]
    for t in range(1, epocas + 1):
        for lote in np.array_split(rng.permutation(len(y)), 10):
            xb, yb = X[lote], Y[lote]
            a = xb @ W1.T + b1
            h = np.maximum(a, 0)
            z = h @ W2.T + b2
            pz = np.exp(z - z.max(1, keepdims=True))
            pz /= pz.sum(1, keepdims=True)
            dz = (pz - yb) / len(lote)
            dh = dz @ W2 * (a > 0)
            g = [dh.T @ xb + 1e-4 * W1, dh.sum(0), dz.T @ h + 1e-4 * W2, dz.sum(0)]
            for k in range(4):
                m[k] = 0.9 * m[k] + 0.1 * g[k]
                v[k] = 0.999 * v[k] + 0.001 * g[k] ** 2
                par[k] -= 3e-3 * (m[k] / (1 - 0.9 ** t)) / (np.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8)
    return par


def main():
    Xe, ye, Xp, yp = datos()
    W1, b1, W2, b2 = entrena(Xe, ye)
    h_e = np.maximum(Xe @ W1.T + b1, 0)
    acierto = float(np.mean(np.argmax(np.maximum(Xp @ W1.T + b1, 0) @ W2.T + b2, 1) == yp))
    s_x = 1 / 255
    s_w = float(np.abs(W1).max() / 127)
    s_h = float(h_e.max() / 255)
    m0, desp = modelo.multiplicador(s_w * s_x / s_h)
    q = {"w1": np.round(W1 / s_w).astype(int).tolist(),
         "b1": np.round(b1 / (s_w * s_x)).astype(int).tolist(),
         "m0": m0, "desp": desp, "s_x": s_x, "s_w": s_w, "s_h": s_h}
    WA = modelo.anchura_acumulador()
    assert max(abs(b) for b in q["b1"]) < 1 << (WA - 2)
    red = {"W1": W1.tolist(), "b1": b1.tolist(), "W2": W2.tolist(), "b2": b2.tolist(),
           "acierto_flotante": acierto, "q": q}
    (AQUI / "red.json").write_text(json.dumps(red))
    print(f"acierto {acierto:.4f}; s_w {s_w:.5f}; s_h {s_h:.5f}; m0 {m0}; desp {desp}")


if __name__ == "__main__":
    main()
