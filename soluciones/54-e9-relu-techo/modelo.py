"""Solución del ejercicio 53.9: el motor 54a con una ReLU recortada programable.

Cada capa lleva además un «techo» de 0 a 255 en los bits 31:24 de la palabra 3 de su descriptor, y la salida es
x' = min(max(a >> S, 0), techo); con techo = 255 es la red de 54a. Todo lo demás (compilador,
memoria externa, modelo de tiempos) es el de hdl/54a-motor-red/modelo.py.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
BASE = AQUI.parents[1] / "hdl" / "54a-motor-red"
_spec = importlib.util.spec_from_file_location("modelo_54a_base", BASE / "modelo.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
sys.path.insert(0, str(BASE))
import redes  # noqa: E402,F401  (el banco lo usa)

P, NZ, Memoria, escrituras, palabras_entrada, forma, ciclos = (
    B.P, B.NZ, B.Memoria, B.escrituras, B.palabras_entrada, B.forma, B.ciclos)


def red(X, capas):
    x = np.asarray(X, np.int64)
    for c in capas:
        a = x @ np.asarray(c["W"], np.int64).T + np.asarray(c["b"], np.int64)
        if c["ult"]:
            clase = np.argmax(a, axis=1)
            return clase, a[np.arange(len(a)), clase], a
        x = np.clip(a >> c["S"], 0, c.get("techo", 255))
    raise ValueError("la red no tiene última capa")


def compila(capas, p=P):
    prog = B.compila(capas, p)
    for l, c in enumerate(capas):
        prog["desc"][4 * l + 3] |= int(c.get("techo", 255)) << 24   # bits 31:24; 23:0, las palabras
    return prog
