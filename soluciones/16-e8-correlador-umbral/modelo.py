"""Modelo de la solución 8 del capítulo 16: el correlador de 16a con detector de umbral registrado."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo16a", Path(__file__).resolve().parents[2] / "hdl" / "16a-correlador" / "modelo.py")
base = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(base)

N, LATENCIA = base.N, base.LATENCIA
UMBRAL = sum(c * c for c in base.coeficientes()) // 2   # la mitad de la energía del patrón
coeficientes, lfsr8 = base.coeficientes, base.lfsr8


def bloques(xs):
    """(suma, det) de cada bloque: det = 1 si la suma supera el umbral."""
    return [(y, int(y > UMBRAL)) for y in base.bloques(xs)]
