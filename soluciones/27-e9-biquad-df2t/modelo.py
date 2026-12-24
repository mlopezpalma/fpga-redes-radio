"""Modelo de la DF-IIt: es el de hdl/27a-biquad, porque con estados de precisión completa las dos formas
suman los mismos cinco productos exactos antes del único redondeo."""
import importlib.util
from pathlib import Path

_ruta = Path(__file__).resolve().parents[2] / "hdl" / "27a-biquad" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_27a", _ruta)
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
globals().update({k: v for k, v in vars(_m).items() if not k.startswith("__")})
LATENCIA = 2
