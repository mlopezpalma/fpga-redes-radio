"""Modelo del decodificador: el de la figura 3-6 de DVI 1.0 que escribe hdl/32b-tmds/modelo.py."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_32b", Path(__file__).resolve().parents[2] / "hdl" / "32b-tmds" / "modelo.py")
TMDS = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(TMDS)
LATENCIA = 1
