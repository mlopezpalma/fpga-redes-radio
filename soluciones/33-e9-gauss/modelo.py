"""Solución del ejercicio 28.9: suavizado gaussiano 3×3 con la ventana de hdl/33a-sobel.

Núcleo [1 2 1; 2 4 2; 1 2 1]/16 con redondeo: (suma + 8) >> 4. Fuera de la imagen da 0. Latencia 4 ciclos.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[2] / "hdl" / "33a-sobel" / "modelo.py")
M28A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M28A)
PESOS = [1, 2, 1, 2, 4, 2, 1, 2, 1]


def gauss(img):
    return [(sum(p * w for p, w in zip(PESOS, v)) + 8) >> 4 if d else 0 for d, v in M28A.ventanas(img)]
