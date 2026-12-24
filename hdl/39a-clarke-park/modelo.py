"""Modelo de referencia de 39a-clarke-park: Clarke por K y Park con el CORDIC de 43b.

Bit a bit igual que rtl/clarke_park.v y rtl/clarke_park.vhd. Enteros de Python.
Entradas: ia, ib con signo de W bits (ic = −ia − ib) y theta, ángulo eléctrico
binario de W bits (2^W = una vuelta). Salidas: id, iq de W + 2 bits.
El CORDIC no se copia: se importa de hdl/43b-cordic/modelo.py.
"""
import importlib.util
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_r = Path(__file__).resolve().parent.parent / "43b-cordic" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_43b_cordic", _r)
CORDIC = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(CORDIC)

W, ITER, G = CORDIC.W, CORDIC.ITER, CORDIC.G
F = 16                                     # bits de fracción de las constantes


def constantes(iter_=ITER, f=F):
    """CK = K·2^F y CB = K/√3·2^F: Clarke por la ganancia del CORDIC."""
    k = 1 / CORDIC.ganancia(iter_)
    return round(k * (1 << f)), round(k / math.sqrt(3) * (1 << f))


CK, CB = constantes()


def latencia(iter_=ITER):
    return 2 + CORDIC.latencia(iter_)      # productos, redondeo y CORDIC


def satura(v, w=W):
    lo, hi = -(1 << (w - 1)), (1 << (w - 1)) - 1
    return min(max(v, lo), hi)


def clarke_k(ia, ib, w=W, ck=CK, cb=CB):
    """(K·iα, K·iβ) redondeados y saturados a w bits."""
    medio = 1 << (F - 1)
    xa = (ck * ia + medio) >> F
    yb = (cb * (ia + 2 * ib) + medio) >> F
    return satura(xa, w), satura(yb, w)


def clarke_park(ia, ib, theta, w=W, iter_=ITER, g=G):
    """(id, iq): (iα, iβ) girado −theta por el CORDIC."""
    ck, cb = constantes(iter_)
    xa, yb = clarke_k(ia, ib, w, ck, cb)
    z = (-theta) & ((1 << w) - 1)
    x, y, _ = CORDIC.cordic(xa, yb, z, w, iter_, g)
    return x, y


def park_inversa(vd, vq, theta, w=W, iter_=ITER, g=G):
    """(vα, vβ): (vd, vq) girado +theta con la ganancia compensada (para el lazo)."""
    ck, _ = constantes(iter_)
    medio = 1 << (F - 1)
    x0 = satura((ck * vd + medio) >> F, w)
    y0 = satura((ck * vq + medio) >> F, w)
    x, y, _ = CORDIC.cordic(x0, y0, theta & ((1 << w) - 1), w, iter_, g)
    return x, y


def ideal(ia, ib, theta, w=W):
    """La misma transformación en coma flotante, para medir el error."""
    t = 2 * math.pi * theta / (1 << w)
    al, be = ia, (ia + 2 * ib) / math.sqrt(3)
    return al * math.cos(t) + be * math.sin(t), -al * math.sin(t) + be * math.cos(t)
