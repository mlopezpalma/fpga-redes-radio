"""Modelo del Gardner con interpolador lineal (ejercicio 42.10): el de hdl/47b-gardner con v2 = 0 y
v1 = 2·(x[m+1] − x[m]); el interpolante es x[m] + μ·(x[m+1] − x[m]), con un multiplicador menos."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_47b", Path(__file__).resolve().parents[2] / "hdl" / "47b-gardner" / "modelo.py")
_b = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_b)

senal = _b.senal
W0, F = _b.W0, _b.F


def Gardner():
    return _b.Gardner(lineal=True)
