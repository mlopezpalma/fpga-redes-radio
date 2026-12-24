"""Modelo del ejercicio 10: el mismo de hdl/03a-segmentado (la cuenta no cambia; solo la latencia, ETAPAS + 1)."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_03a", Path(__file__).resolve().parents[2] / "hdl" / "03a-segmentado" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
W, F, horner, a_q, latencia, envuelve = _m.W, _m.F, _m.horner, _m.a_q, _m.latencia, _m.envuelve
ETAPAS_DEF = 8
