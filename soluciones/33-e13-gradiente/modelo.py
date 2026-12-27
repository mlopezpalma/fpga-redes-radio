"""Modelo del ejercicio 13 del capítulo 33: gradiente morfológico en grises, máximo menos mínimo de la ventana de 3 × 3
de 33a (0 si la ventana no cae entera en la imagen). Usa la ventana y la foto de hdl/33a-sobel."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[2] / "hdl" / "33a-sobel" / "modelo.py")
M33A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M33A)

LATENCIA = 4


def gradiente(img):
    return [max(w) - min(w) if d else 0 for d, w in M33A.ventanas(img)]
