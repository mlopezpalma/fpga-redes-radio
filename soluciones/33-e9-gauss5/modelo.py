"""Modelo del ejercicio 9 del capítulo 33: gaussiano 5 × 5 separable, (1, 4, 6, 4, 1)ᵀ(1, 4, 6, 4, 1)/256, con redondeo
al más cercano; la salida del píxel (y, x) es la ventana de las líneas y − 4 … y y las columnas x − 4 … x, y 0 si no cabe.
Usa la foto de hdl/33a-sobel."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[2] / "hdl" / "33a-sobel" / "modelo.py")
M33A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M33A)

G = (1, 4, 6, 4, 1)
LATENCIA = 4


def gauss5(img):
    alto, ancho = len(img), len(img[0])
    out = []
    for y in range(alto):
        for x in range(ancho):
            if y >= 4 and x >= 4:
                s = sum(G[r] * G[c] * img[y - 4 + r][x - 4 + c] for r in range(5) for c in range(5))
                out.append((s + 128) >> 8)
            else:
                out.append(0)
    return out
