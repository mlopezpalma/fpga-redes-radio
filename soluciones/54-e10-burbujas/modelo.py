"""Solución del ejercicio 53.10: el motor 54a con un contador de burbujas.

La salida burbujas, válida con val_sal, son los ciclos de cálculo sin peso de la inferencia: el
segundo valor de modelo.ciclos() de hdl/54a-motor-red, que se reutiliza entero.
"""
import importlib.util
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
BASE = AQUI.parents[1] / "hdl" / "54a-motor-red"
_spec = importlib.util.spec_from_file_location("modelo_54a_base", BASE / "modelo.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
sys.path.insert(0, str(BASE))
import redes  # noqa: E402,F401  (el banco lo usa)

P, NZ, Memoria, escrituras, palabras_entrada, forma, ciclos, red, compila, lam = (
    B.P, B.NZ, B.Memoria, B.escrituras, B.palabras_entrada, B.forma, B.ciclos, B.red, B.compila, B.lam)
L_LIM = (1 << B.AF) - B.T - 2       # la mayor latencia sin burbujas según la ecuación de la FIFO
