"""Modelo de la suma recursiva: la misma salida que la suma de ventana de 07a."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_07a", Path(__file__).resolve().parents[2] / "hdl" / "07a-suma-ventana" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
suma_ventana = _m.suma_ventana


def latencia(N, ARQ=None):
    """Un solo registro entre x e y."""
    return 1
