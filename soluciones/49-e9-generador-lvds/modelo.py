"""Modelo de 49-e9: el bus que debe salir del generador es el de modelo.bus() de 49a, un ciclo después de
cada «toma». Aquí se reutiliza el modelo de 49a, que es la especificación del formato."""
import importlib.util
from pathlib import Path

_r = Path(__file__).resolve().parents[2] / "hdl" / "49a-lvds-iq" / "modelo.py"
_s = importlib.util.spec_from_file_location("modelo_49a", _r)
LVDS = importlib.util.module_from_spec(_s)
_s.loader.exec_module(LVDS)


def bus(muestras, modo2r):
    return LVDS.bus(muestras, modo2r)
