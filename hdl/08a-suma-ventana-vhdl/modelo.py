"""El modelo de 08a es el de 07a: una sola especificación para la versión SystemVerilog y la VHDL."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_07a", Path(__file__).resolve().parents[1] / "07a-suma-ventana" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
globals().update({k: v for k, v in vars(_m).items() if not k.startswith("_")})
