"""Modelo de 19b-soc-picorv32: lo que el programa de sw/programa.c escribe en SALIDA.

Por cada talla n: el producto escalar en software, sus ciclos y sus instrucciones;
el mismo con el acelerador, sus ciclos y sus instrucciones; y RES con DESPL = 8.
Los ciclos y las instrucciones no los fija el modelo: los mide el banco.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_19a", Path(__file__).resolve().parents[1] / "19a-acelerador-wb" / "modelo.py")
acel = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(acel)

TALLAS = [4, 8, 16, 32, 64, 128, 256]
DESPL = 8
FIN = 0x19B0FFFF
DIR_X, DIR_W = 0x800, 0xC00          # donde el banco deja los vectores


def resultados(x, w):
    """Lista de (n, producto, RES) que debe dar el programa para cada talla."""
    r = []
    for n in TALLAS:
        p = acel.producto_escalar(x[:n], w[:n])
        r.append((n, p, acel.relu8(p & acel.MASCARA, DESPL)))
    return r


def palabras(v):
    """Vector de int8 → palabras de 32 bits para escribir en la RAM."""
    return acel.empaqueta(v)
