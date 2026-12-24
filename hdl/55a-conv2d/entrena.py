"""Entrena la CNN pequeña del capítulo 55 con MNIST, la cuantifica a 8 bits y escribe red.json.

Red: 28×28×1 → conv 3×3 (4 canales) + ReLU → máx. 2×2 → conv 3×3 (8 canales) + ReLU →
máx. 2×2 → densa 200 → 10. Convoluciones «válidas» (sin relleno), como las hace el hardware.

1. Coma flotante con NumPy: im2col, retropropagación escrita a mano, Adam, semilla 49.
2. Cuantificación tras el entrenamiento (la del capítulo 51): pesos con signo de 8 bits,
   simétricos por canal de salida; activaciones sin signo de 8 bits con punto cero 0 y
   escala calibrada con 10 000 imágenes de entrenamiento; sesgos de 32 bits; requantización
   con M = m0·2^-desp (m0 de 16 bits).
3. Precisión en coma flotante y en enteros (modelo.cnn) sobre las 10 000 imágenes de prueba.

Datos: MNIST, leído con hdl/53a-mlp-mnist/mnist.py (licencia y procedencia en su cabecera).
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/55a-conv2d/entrena.py
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import modelo  # noqa: E402


def _mnist():
    spec = importlib.util.spec_from_file_location("mnist48", AQUI.parent / "53a-mlp-mnist" / "mnist.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


SEMILLA = 49
EPOCAS, LOTE, ETA = 6, 64, 0.003
C1, C2, NC = 4, 8, 10


def ventanas(x):
    """(N, H, W, C) → (N, H-2, W-2, C·9), orden (canal, fila, columna) como los pesos."""
    v = np.lib.stride_tricks.sliding_window_view(x, (3, 3), axis=(1, 2))   # N, H-2, W-2, C, 3, 3
    n, h, w, c = v.shape[:4]
    return v.reshape(n, h, w, c * 9)


def col2im(dv, forma):
    """Inversa (suma) de ventanas: dv (N, H-2, W-2, C·9) → (N, H, W, C)."""
    n, h, w, c = forma
    dv = dv.reshape(n, h - 2, w - 2, c, 3, 3)
    dx = np.zeros(forma)
    for r in range(3):
        for s in range(3):
            dx[:, r:r + h - 2, s:s + w - 2, :] += dv[:, :, :, :, r, s]
    return dx


def maximo(a):
    """Máximo 2×2 (descarta la última fila y columna si son impares) y su máscara."""
    n, h, w, c = a.shape
    h2, w2 = h // 2, w // 2
    b = a[:, :2 * h2, :2 * w2].reshape(n, h2, 2, w2, 2, c)
    m = b.max(axis=(2, 4))
    masc = b == m[:, :, None, :, None, :]
    return m, masc


def maximo_atras(dm, masc, forma):
    n, h, w, c = forma
    h2, w2 = dm.shape[1:3]
    d = masc * dm[:, :, None, :, None, :]
    d = d / np.maximum(masc.sum(axis=(2, 4), keepdims=True), 1)
    dx = np.zeros(forma)
    dx[:, :2 * h2, :2 * w2] = d.reshape(n, 2 * h2, 2 * w2, c)
    return dx


def adelante(X, p):
    c1 = ventanas(X)
    z1 = c1 @ p["W1"].reshape(C1, -1).T + p["b1"]
    a1 = np.maximum(z1, 0)
    m1, k1 = maximo(a1)
    c2 = ventanas(m1)
    z2 = c2 @ p["W2"].reshape(C2, -1).T + p["b2"]
    a2 = np.maximum(z2, 0)
    m2, k2 = maximo(a2)
    f = m2.reshape(len(X), -1)
    z3 = f @ p["W3"].T + p["b3"]
    return dict(c1=c1, z1=z1, a1=a1, m1=m1, k1=k1, c2=c2, z2=z2, a2=a2, m2=m2, k2=k2, f=f, z3=z3)


def gradientes(X, y, p):
    e = adelante(X, p)
    n = len(X)
    z = e["z3"] - e["z3"].max(axis=1, keepdims=True)
    pr = np.exp(z) / np.exp(z).sum(axis=1, keepdims=True)
    perd = -np.mean(np.log(pr[np.arange(n), y] + 1e-12))
    d3 = pr
    d3[np.arange(n), y] -= 1
    d3 /= n
    g = {"W3": d3.T @ e["f"], "b3": d3.sum(0)}
    dm2 = (d3 @ p["W3"]).reshape(e["m2"].shape)
    dz2 = maximo_atras(dm2, e["k2"], e["a2"].shape) * (e["z2"] > 0)
    g["W2"] = (dz2.reshape(-1, C2).T @ e["c2"].reshape(-1, 9 * C1)).reshape(p["W2"].shape)
    g["b2"] = dz2.sum(axis=(0, 1, 2))
    dc2 = dz2 @ p["W2"].reshape(C2, -1)
    dm1 = col2im(dc2, e["m1"].shape)
    dz1 = maximo_atras(dm1, e["k1"], e["a1"].shape) * (e["z1"] > 0)
    g["W1"] = (dz1.reshape(-1, C1).T @ e["c1"].reshape(-1, 9)).reshape(p["W1"].shape)
    g["b1"] = dz1.sum(axis=(0, 1, 2))
    return perd, g


def entrena(X, y, rng):
    def he(*forma, fan):
        return rng.normal(0, np.sqrt(2 / fan), forma)
    p = {"W1": he(C1, 1, 3, 3, fan=9), "b1": np.zeros(C1),
         "W2": he(C2, C1, 3, 3, fan=9 * C1), "b2": np.zeros(C2),
         "W3": he(NC, 5 * 5 * C2, fan=200) / np.sqrt(2), "b3": np.zeros(NC)}
    m = {k: np.zeros_like(v) for k, v in p.items()}
    v = {k: np.zeros_like(v) for k, v in p.items()}
    t = 0
    for ep in range(EPOCAS):
        orden = rng.permutation(len(X))
        eta = ETA * 0.5 * (1 + np.cos(np.pi * ep / EPOCAS))
        acum = 0.0
        for i in range(0, len(X), LOTE):
            idx = orden[i:i + LOTE]
            perd, g = gradientes(X[idx], y[idx], p)
            acum += perd * len(idx)
            t += 1
            for k in p:
                m[k] = 0.9 * m[k] + 0.1 * g[k]
                v[k] = 0.999 * v[k] + 0.001 * g[k] ** 2
                p[k] -= eta * (m[k] / (1 - 0.9 ** t)) / (np.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8)
        print(f"época {ep + 1}: pérdida {acum / len(X):.4f}", flush=True)
    return p


def precision_float(X, y, p):
    ok = 0
    for i in range(0, len(X), 500):
        ok += int((adelante(X[i:i + 500], p)["z3"].argmax(1) == y[i:i + 500]).sum())
    return ok / len(X)


# ---------------------------------------------------------------- cuantificación
def cuantifica(p, Xcal):
    """Red en enteros (dict de listas) según el capítulo 51: ver la cabecera."""
    e = adelante(Xcal, p)
    s_x = 1 / 255
    s_a1 = float(e["a1"].max()) / 255
    s_a2 = float(e["a2"].max()) / 255
    red = {"s_x": s_x, "s_a1": s_a1, "s_a2": s_a2}

    def capa(W, b, s_in, s_out, nombre):
        co = W.shape[0]
        s_w = np.abs(W.reshape(co, -1)).max(axis=1) / 127
        Wq = np.clip(np.round(W / s_w.reshape(-1, *[1] * (W.ndim - 1))), -127, 127).astype(int)
        bq = np.round(b / (s_in * s_w)).astype(int)
        red[nombre] = {"W": Wq.tolist(), "b": bq.tolist(), "s_w": s_w.tolist()}
        if s_out is not None:
            req = [modelo.multiplicador(float(s_in * s_w[o] / s_out)) for o in range(co)]
            red[nombre]["m0"] = [r[0] for r in req]
            red[nombre]["desp"] = [r[1] for r in req]

    capa(p["W1"], p["b1"], s_x, s_a1, "conv1")
    capa(p["W2"], p["b2"], s_a1, s_a2, "conv2")
    capa(p["W3"], p["b3"], s_a2, None, "densa")
    return red


def main():
    rng = np.random.default_rng(SEMILLA)
    mn = _mnist()
    Xe, ye = mn.cargar("train")
    Xp, yp = mn.cargar("test")
    Xef = (Xe / 255.0).reshape(-1, 28, 28, 1)
    Xpf = (Xp / 255.0).reshape(-1, 28, 28, 1)
    t0 = time.time()
    p = entrena(Xef, ye.astype(int), rng)
    t_ent = time.time() - t0
    pf = precision_float(Xpf, yp, p)
    print(f"precisión en coma flotante: {pf:.4f} ({t_ent:.0f} s)")
    red = cuantifica(p, Xef[:10000])
    red["semilla"], red["epocas"], red["lote"] = SEMILLA, EPOCAS, LOTE
    (AQUI / "red.json").write_text(json.dumps(red, indent=1), encoding="utf-8")
    R = modelo.carga_red()
    img = Xp.reshape(-1, 28, 28).astype(np.int64)
    clases = modelo.clasifica(R, img)
    pq = float((clases == yp).mean())
    print(f"precisión en enteros de 8 bits: {pq:.4f}")
    # coincidencia de clase entre la red en coma flotante y la de enteros
    zf = np.concatenate([adelante(Xpf[i:i + 500], p)["z3"].argmax(1) for i in range(0, 10000, 500)])
    res = {"precision_float": pf, "precision_int8": pq, "coinciden": float((zf == clases).mean()),
           "segundos_entrenamiento": t_ent, "parametros": int(sum(v.size for v in p.values())),
           "fallos_int8": [int(i) for i in np.nonzero(clases != yp)[0][:50]]}
    (AQUI / "resultados.json").write_text(json.dumps(res, indent=1), encoding="utf-8")
    modelo.escribe_rtl(R)
    # las 16 primeras imágenes de prueba, para el banco (no depende de los datos de 53a)
    np.savez_compressed(AQUI / "tb" / "mnist16.npz", x=Xp[:16].reshape(-1, 28, 28), y=yp[:16])
    print(json.dumps({k: v for k, v in res.items() if k != "fallos_int8"}))


if __name__ == "__main__":
    main()
