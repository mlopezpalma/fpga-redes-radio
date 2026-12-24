"""El modelo es el de hdl/32b-tmds (la norma): guardar cnt/2 no cambia ningún carácter."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_32b", Path(__file__).resolve().parents[2] / "hdl" / "32b-tmds" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
globals().update({k: v for k, v in vars(_m).items() if not k.startswith("__")})
