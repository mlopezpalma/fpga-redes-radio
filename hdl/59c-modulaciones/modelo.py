"""Modelo bit a bit de 59c-modulaciones: la red 28-32-16-7 del capítulo 48 en enteros de 8 bits,
calculada con P = 8 neuronas de 51a (rtl/neurona.v, sin copiarla) que se reutilizan capa a capa.

Entrada: los 28 rasgos de calculos/cap48_sim.py, tipificados (f - mu)/sd y cuantificados sin signo con
punto cero: x = sat8(round(f/s_x) + 128). Cada capa l, neurona j:
    acc = b'_j + Σ_i w_ji·x_i          w con signo de 8 bits; b' ya lleva el punto cero de la entrada
    y_j = requant(acc, m0_l, desp_l)   la de 51a: min(max(floor(acc·m0/2^desp + 1/2), 0), 255)
En la capa 3 el sesgo lleva además +round(128/M3): los logits salen como bytes con su cero en 128.
Clase = el primer índice con el byte mayor. Pesos en rtl/pesos.hex (una palabra de P pesos por
dirección: capa, pasada, entrada), sesgos en rtl/sesgos.hex y m0, desp en rtl/requant.vh.
"""
import importlib.util
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
RTL = AQUI / "rtl"
_spec = importlib.util.spec_from_file_location("modelo_51a", AQUI.parent / "51a-neurona" / "modelo.py")
M46 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M46)

DIMS = [28, 32, 16, 7]
P = 8
WA = M46.anchura_acumulador()          # 25 bits: los del acumulador y los sesgos
LATENCIA = M46.LATENCIA


def pasadas(n):
    return -(-n // P)


def base_pesos(l):
    """Primera dirección de la capa l (1, 2, 3) en pesos.hex."""
    return sum(pasadas(DIMS[k + 1]) * DIMS[k] for k in range(l - 1))


def base_sesgos(l):
    return sum(pasadas(DIMS[k + 1]) * P for k in range(l - 1))


def red(X, capas):
    """X (n, 28) enteros 0…255; capas = [(W (out, in), b', m0, desp)] × 3. Devuelve (clase, y3, ys)."""
    h = np.asarray(X, np.int64)
    ys = []
    for W, b, m0, desp in capas:
        acc = h @ np.asarray(W, np.int64).T + np.asarray(b, np.int64)
        t = (acc * m0) >> (desp - 1)
        h = np.clip((t + 1) >> 1, 0, 255)
        ys.append(h)
    return np.argmax(h, axis=1), h, ys


def escribe(capas, rtl=RTL):
    pal, ses = [], []
    for W, b, _, _ in capas:
        m, n = W.shape
        for q in range(pasadas(m)):
            for i in range(n):
                v = 0
                for k in range(P):
                    j = q * P + k
                    v |= (int(W[j, i]) & 0xFF if j < m else 0) << (8 * k)
                pal.append(v)
            for k in range(P):
                j = q * P + k
                ses.append((int(b[j]) if j < m else 0) & ((1 << WA) - 1))
    (rtl / "pesos.hex").write_text("".join(f"{v:016x}\n" for v in pal))
    (rtl / "sesgos.hex").write_text("".join(f"{v:07x}\n" for v in ses))
    lin = ["// lo escribe entrena.py: requantización de cada capa, M = m0·2^-desp"]
    for l, (_, _, m0, desp) in enumerate(capas, 1):
        lin.append(f"localparam [15:0] M0_{l} = 16'd{m0};")
        lin.append(f"localparam [5:0]  D_{l} = 6'd{desp};")
    (rtl / "requant.vh").write_text("\n".join(lin) + "\n")


def cargar(rtl=RTL):
    pal = [int(t, 16) for t in (rtl / "pesos.hex").read_text().split()]
    ses = [int(t, 16) for t in (rtl / "sesgos.hex").read_text().split()]
    rq = (rtl / "requant.vh").read_text()
    capas = []
    for l in (1, 2, 3):
        n, m = DIMS[l - 1], DIMS[l]
        W = np.zeros((m, n), np.int64)
        b = np.zeros(m, np.int64)
        for q in range(pasadas(m)):
            for i in range(n):
                v = pal[base_pesos(l) + q * n + i]
                for k in range(P):
                    j = q * P + k
                    if j < m:
                        c = (v >> (8 * k)) & 0xFF
                        W[j, i] = c - 256 if c > 127 else c
            for k in range(P):
                j = q * P + k
                if j < m:
                    c = ses[base_sesgos(l) + q * P + k]
                    b[j] = c - (1 << WA) if c >> (WA - 1) else c
        m0 = int(re.search(rf"M0_{l} = 16'd(\d+)", rq).group(1))
        desp = int(re.search(rf"D_{l} = 6'd(\d+)", rq).group(1))
        capas.append((W, b, m0, desp))
    return capas


def inferencia(X, rtl=RTL):
    return red(X, cargar(rtl))


def ciclos():
    """Ciclos de una decisión desde el primer byte: carga, pasadas, vaciado de cada capa y argmax."""
    c = DIMS[0]
    for l in (1, 2, 3):
        c += pasadas(DIMS[l]) * DIMS[l - 1] + LATENCIA + 2
    return c + DIMS[3] + 1
