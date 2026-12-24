"""Modelo del ejercicio 36.9: la salida de 41a con un umbral de confianza sobre la SAD mínima."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_41a", Path(__file__).resolve().parents[2] / "hdl" / "41a-estereo-sad" / "modelo.py")
sad = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sad)

UMBRAL = 300


def estereo_umbral(izq, der, umbral=UMBRAL):
    """(fiable, disp, sad) de cada píxel de entrada, en orden de barrido."""
    out = []
    for dentro, d, s in sad.estereo(izq, der, 16):
        ok = int(dentro and s <= umbral)
        out.append((ok, d if ok else 0, s))
    return out
