"""Modelo de la solución 36-e10: el de hdl/36c-prbs con N = 31, T = 28 y W = 16."""
import importlib.util
from pathlib import Path

_s = importlib.util.spec_from_file_location("modelo_36c", Path(__file__).resolve().parents[2] / "hdl" /
                                            "36c-prbs" / "modelo.py")
P = importlib.util.module_from_spec(_s)
_s.loader.exec_module(P)
N, T, W = 31, 28, 16


def genera(n, inyecta=()):
    return P.genera(n, N, T, W, inyecta)


def comprueba(palabras):
    return P.comprueba(palabras, N, T, W)
