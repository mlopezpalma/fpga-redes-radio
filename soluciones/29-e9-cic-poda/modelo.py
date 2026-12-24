"""Modelo del CIC con poda de Hogenauer (ejercicio 24.9): el de hdl/29a-cic con la poda que calcula su función
poda_hogenauer(). Mismos parámetros por defecto: R = 16, N = 4, M = 1, 16 → 16 bits."""
import importlib.util
from pathlib import Path

_r = Path(__file__).resolve().parents[2] / "hdl" / "29a-cic" / "modelo.py"
_s = importlib.util.spec_from_file_location("modelo_29a", _r)
base = importlib.util.module_from_spec(_s)
_s.loader.exec_module(base)

R, N, M, WIN, WOUT = base.R, base.N, base.M, base.WIN, base.WOUT
PODA = base.poda_hogenauer(R, N, M, WIN, WOUT)      # [1, 4, 7, 10, 11, 12, 13, 14, 16]
LATENCIA = base.LATENCIA


def cic(xs):
    return base.cic(xs, R, N, M, WIN, WOUT, poda=PODA)


def exacta(xs):
    """Salida ideal en LSB de salida (real), con el retardo de los integradores segmentados."""
    b = base.bits(R, N, M, WIN)
    return [v / 2 ** (b - WOUT) for v in base.cic_exacto([0] * (N - 1) + xs, R, N, M)]
