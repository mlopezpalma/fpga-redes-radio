"""Las dos redes que ejecuta el motor 54a, en el formato de modelo.py (lista de capas).

- red_53a(): la 784-32-10 del capítulo 53, con sus mismos pesos (los .hex de hdl/53a-mlp-mnist/rtl).
- red_grande(): una 784-256-128-10 que no cabe en la BRAM de una ECP5 25K ni de una Tang Nano 20K;
  la entrena y la cuantifica entrena.py y queda en red_grande.npz.
- mnist(): las imágenes de prueba de MNIST, con el lector de 53a.
"""
import importlib.util
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
D52 = AQUI.parent / "53a-mlp-mnist"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MODELO_52A = _mod("modelo_53a_motor", D52 / "modelo.py")
MNIST = _mod("mnist_53a_motor", D52 / "mnist.py")


def red_53a():
    W1, b1, S1, W2, b2 = MODELO_52A.cargar_pesos(D52 / "rtl")
    return [{"W": W1, "b": b1, "S": S1, "ult": False}, {"W": W2, "b": b2, "S": 0, "ult": True}]


def red_grande():
    d = np.load(AQUI / "red_grande.npz")
    n = int(d["capas"])
    return [{"W": d[f"W{l}"], "b": d[f"b{l}"], "S": int(d[f"S{l}"]), "ult": l == n - 1} for l in range(n)]


def mnist(conjunto="test"):
    return MNIST.cargar(conjunto)
