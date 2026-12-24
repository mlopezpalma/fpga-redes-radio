"""Modelo del ejercicio 19.10: el mismo mapa y las mismas cuentas que 19a.

Se reutiliza hdl/19a-acelerador-wb/modelo.py; cambia el protocolo, no la función.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_19a", Path(__file__).resolve().parents[2] / "hdl" / "19a-acelerador-wb" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
Acelerador, empaqueta, producto_escalar, con_signo = (
    _m.Acelerador, _m.empaqueta, _m.producto_escalar, _m.con_signo)
