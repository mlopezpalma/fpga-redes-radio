"""Modelo de 21-e9: el de 21a (registros desde registros.yaml) visto por Wishbone.

Con EN = 0 el núcleo no cambia nada y cada acceso es una transacción entera:
basta el modelo de registros de 21a. ERR sustituye a SLVERR.
"""
import importlib.util
import sys
from pathlib import Path

D21A = Path(__file__).resolve().parents[2] / "hdl" / "21a-pwm-axil"
sys.path.insert(0, str(D21A))                 # genera.py, que usa su modelo
_spec = importlib.util.spec_from_file_location("modelo_21a", D21A / "modelo.py")
m21a = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(m21a)

Registros, SLVERR = m21a.Registros, m21a.SLVERR
ciclo_de_trabajo = m21a.ciclo_de_trabajo
