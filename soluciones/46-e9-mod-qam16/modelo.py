"""Modelo del modulador 16-QAM (solución 41.9): el de hdl/46a-mod-qpsk con el mapeo Gray de 16 puntos."""
import importlib.util
from pathlib import Path

import numpy as np


def _mod():
    ruta = Path(__file__).resolve().parents[2] / "hdl" / "46a-mod-qpsk" / "modelo.py"
    spec = importlib.util.spec_from_file_location("modelo_46a", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _mod()
L = MOD.L
NIVEL = {0b00: 3, 0b01: 1, 0b11: -1, 0b10: -3}


def mapea(d):
    d = np.asarray(d, dtype=np.int64)
    niv = np.array([NIVEL[k] for k in range(4)], dtype=np.int64)
    return niv[(d >> 2) & 3], niv[d & 3]


def modula(d, c=None):
    c = MOD.COEF if c is None else c
    ai, aq = mapea(d)
    return MOD.fir(MOD.rellena(ai), c, MOD.FRAC), MOD.fir(MOD.rellena(aq), c, MOD.FRAC)
