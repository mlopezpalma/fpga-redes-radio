"""Solución del ejercicio 48.10: la red de 53a con la segunda clase y el margen.

La red y los pesos son los de hdl/53a-mlp-mnist (copiados en rtl/). La segunda clase es la del
segundo logit mayor; en un empate gana el índice menor (orden estable). margen = z[clase] − z[clase2].
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
BASE = AQUI.parents[1] / "hdl" / "53a-mlp-mnist"
spec = importlib.util.spec_from_file_location("modelo_53a_base", BASE / "modelo.py")
BASE_M = importlib.util.module_from_spec(spec)
spec.loader.exec_module(BASE_M)
sys.path.insert(0, str(BASE))
import mnist  # noqa: E402,F401

palabras_imagen = BASE_M.palabras_imagen


def inferencia(X):
    """(clase, punt, clase2, margen) de cada imagen."""
    _, _, z, _ = BASE_M.inferencia(X, AQUI / "rtl")
    orden = np.argsort(-z, axis=1, kind="stable")
    c1, c2 = orden[:, 0], orden[:, 1]
    fila = np.arange(len(z))
    return c1, z[fila, c1], c2, z[fila, c1] - z[fila, c2]


def fallos_dudosos(X, y, fraccion=0.1):
    """Cuántos fallos tienen un margen menor que fraccion · (margen mayor del conjunto)."""
    c1, _, _, m = inferencia(X)
    mal = c1 != y
    return int(np.sum(mal & (m < fraccion * m.max()))), int(np.sum(mal))
