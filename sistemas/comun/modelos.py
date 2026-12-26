"""Carga el modelo.py de un diseño de hdl/ por su carpeta (para componer los modelos de las IP de un sistema)."""
import importlib.util
import sys
from pathlib import Path

HDL = Path(__file__).resolve().parents[2] / "hdl"
sys.dont_write_bytecode = True


def carga(diseno: str):
    ruta = HDL / diseno / "modelo.py"
    spec = importlib.util.spec_from_file_location("modelo_" + diseno.replace("-", "_"), ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m
