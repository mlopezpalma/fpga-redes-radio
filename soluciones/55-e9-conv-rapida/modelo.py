"""Ejercicio 9 del capítulo 55: la CNN de 55a con conv2 desenrollada (P_I = P_O = 2).

Reutiliza el modelo y la red de hdl/55a-conv2d; solo cambian el paralelismo de conv2
(F = 2·4 = 8 ciclos por píxel, 36 productos por ciclo) y la separación de la cámara
(S = 4 ciclos, F1 = 4 ≤ S y F2 = 8 ≤ 2S). Uso: python modelo.py → rtl/c1_*.hex y rtl/c2_*.hex.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_55a", Path(__file__).resolve().parents[2] / "hdl" / "55a-conv2d" / "modelo.py")
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)

AQUI, carga_red, capas, densa, clasifica = _m.AQUI, _m.carga_red, _m.capas, _m.densa, _m.clasifica
ciclos_por_pixel = _m.ciclos_por_pixel
CAPAS = {1: dict(ANCHO=28, CI=1, CO=4, PI=1, PO=1),
         2: dict(ANCHO=13, CI=4, CO=8, PI=2, PO=2)}
SEPARACION = 4

if __name__ == "__main__":
    _m.CAPAS = CAPAS
    _m.escribe_rtl(carga_red(), Path(__file__).resolve().parent / "rtl")
