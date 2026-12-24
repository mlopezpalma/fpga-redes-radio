"""Modelo bit a bit de 57-e10 (copia del de hdl/57a-mlp-hls4ml): la red 64-16-10 en enteros.

    x  = píxel 0..16 (ap_ufixed<5,1>: el valor es x/16)
    a1 = Σ_i W1[j,i]·x[i] + (b1[j] << desp_b1)         exacto en el acumulador
    h  = min(max(a1 >> desp_h, 0), 2^bits_h − 1)        ReLU: trunca y satura
    z  = Σ_j W2[k,j]·h[j] + (b2[k] << desp_b2)          exacto; el logit vale z/2^frac_z
    clase = el primer k con el z mayor (la red no lleva softmax)
W1, b1, W2 y b2 son los enteros de ap_fixed<W,3,AP_RND,AP_SAT> que hls4ml escribe en el
proyecto; hls/genera.py los guarda en rtl/pesos.json con los desplazamientos.
"""
import json
from pathlib import Path

import numpy as np

PESOS = Path(__file__).resolve().parent / "rtl" / "pesos.json"
N0, N1, N2 = 64, 16, 10


def carga(ruta=PESOS):
    return json.loads(Path(ruta).read_text())


def red(pix, p):
    """Inferencia de un lote de píxeles (n, 64) enteros 0..16: (clase, z, h)."""
    x = np.asarray(pix, np.int64)
    W1, b1 = np.asarray(p["W1"], np.int64), np.asarray(p["b1"], np.int64)
    W2, b2 = np.asarray(p["W2"], np.int64), np.asarray(p["b2"], np.int64)
    a1 = x @ W1.T + (b1 << p["desp_b1"])                  # exacto
    h = np.clip(a1 >> p["desp_h"], 0, (1 << p["bits_h"]) - 1)  # ReLU
    z = h @ W2.T + (b2 << p["desp_b2"])                   # exacto
    return np.argmax(z, axis=1), z, h


def empaqueta(pix, bits=5):
    """Las 64 entradas en un vector de 320 bits: la entrada i en los bits 5i+4..5i."""
    v = 0
    for i, x in enumerate(pix):
        v |= (int(x) & ((1 << bits) - 1)) << (bits * i)
    return v


def con_signo(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def digitos():
    """Los 450 dígitos de prueba de hls/entrena.py: (píxeles 0..16, etiqueta)."""
    aqui = Path(__file__).resolve().parent
    npz = aqui / "hls" / "red_float.npz"
    if not npz.exists():                  # un diseño de soluciones/ usa los datos de 57a
        npz = aqui.parents[1] / "hdl" / "57a-mlp-hls4ml" / "hls" / "red_float.npz"
    d = np.load(npz)
    return np.rint(d["Xp"] * 16).astype(np.int64), d["yp"].astype(np.int64)


if __name__ == "__main__":
    pix, y = digitos()
    clase, z, h = red(pix, carga())
    print("exactitud del modelo en enteros:", (clase == y).mean())
