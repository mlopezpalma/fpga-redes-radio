"""Modelo de referencia del filtro de mediana 3×3 (bit a bit igual que rtl/mediana.v).

Reutiliza la ventana y la imagen de prueba de hdl/33a-sobel (modelo.py de 33a: convenios de la interfaz).
"""
import importlib.util
import random
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[1] / "33a-sobel" / "modelo.py")
M28A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M28A)

LATENCIA = 5   # ciclos de val_e a val_s: 2 de la ventana y 3 de la red

# red de 19 comparadores (Paeth, 1990; Devillard, 1998) en nueve capas; (i, j) deja el menor en i
CAPAS = [[(1, 2), (4, 5), (7, 8)], [(0, 1), (3, 4), (6, 7)], [(1, 2), (4, 5), (7, 8)],
         [(0, 3), (5, 8), (4, 7)], [(3, 6), (1, 4), (2, 5)], [(4, 7)],
         [(4, 2)], [(6, 4)], [(4, 2)]]


def red(w):
    """La mediana por la red de comparadores (la que hace el hardware)."""
    p = list(w)
    for capa in CAPAS:
        for i, j in capa:
            if p[i] > p[j]:
                p[i], p[j] = p[j], p[i]
    return p[4]


def mediana(img):
    """Salida de mediana.v para cada píxel de entrada, en orden de barrido (0 fuera de la imagen)."""
    return [sorted(w)[4] if d else 0 for d, w in M28A.ventanas(img)]


def sal_y_pimienta(img, p, semilla=28):
    """Ruido impulsivo: cada píxel pasa a 0 o a 255 con probabilidad p (mitad y mitad)."""
    rng = random.Random(semilla)
    out = []
    for fila in img:
        nueva = []
        for v in fila:
            u = rng.random()
            nueva.append(0 if u < p / 2 else 255 if u < p else v)
        out.append(nueva)
    return out
