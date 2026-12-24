"""Modelo de la media de ventana: la suma de 07a, más N/2 y desplazada L bits (suelo)."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_07a", Path(__file__).resolve().parents[2] / "hdl" / "07a-suma-ventana" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)


def media_ventana(muestras, N=8):
    L = (N - 1).bit_length()
    return [(s + N // 2) >> L for s in _m.suma_ventana(muestras, N)]   # >> de Python es el suelo


def latencia(N, ARQ):
    return _m.latencia(N, ARQ) + 1
