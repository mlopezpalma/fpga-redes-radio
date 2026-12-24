"""Modelo del ejercicio 23.9: el mismo de hdl/28a-fft. Tres productos dan el mismo entero que cuatro."""
import importlib.util
from pathlib import Path

_p = Path(__file__).resolve().parents[2] / "hdl" / "28a-fft" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_28a", _p)
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
fft, latencia = _m.fft, _m.latencia
