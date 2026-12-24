"""Modelo del ejercicio 9: el de hdl/03b-sincronizador con N = 3 biestables en cada sincronizador."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_03b", Path(__file__).resolve().parents[2] / "hdl" / "03b-sincronizador" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
N, D = 3, _m.D
TA, TB, DESFASE_B = _m.TA, _m.TB, _m.DESFASE_B
flancos = _m.flancos


def simula(entradas, rst_b, ta=TA, tb=TB, desfase=DESFASE_B, n=N):
    return _m.simula(entradas, rst_b, ta, tb, desfase, n)
