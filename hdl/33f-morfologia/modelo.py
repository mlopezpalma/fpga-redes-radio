"""Modelo de referencia del umbral y la morfología binaria 3×3 (bit a bit igual que rtl/morfologia.v).

Reutiliza la ventana y la foto de prueba de hdl/33a-sobel. b = (w > umbral) en cada píxel de la ventana; modo 1 es la
erosión (los nueve a 1), modo 2 la dilatación (alguno a 1) y los modos 0 y 3 el umbral del píxel central. El 1 sale
como 255; fuera de la imagen, 0. Cada pasada desplaza la imagen un píxel en x y otro en y (la latencia de la ventana
de 33a): apertura y cierre son dos pasadas seguidas.
"""
import importlib.util
import random
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[1] / "33a-sobel" / "modelo.py")
M33A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M33A)

LATENCIA = 4   # ciclos de val_e a val_s: 2 de la ventana, comparadores y AND/OR
UMBRAL, EROSION, DILATACION = 0, 1, 2


def morfologia_ventana(w, umbral, modo, bpp=8):
    b = [p > umbral for p in w]
    r = all(b) if modo == EROSION else any(b) if modo == DILATACION else b[4]
    return (1 << bpp) - 1 if r else 0


def morfologia(img, umbral, modo, bpp=8):
    """Salida de morfologia.v para cada píxel de entrada, en orden de barrido."""
    return [morfologia_ventana(w, umbral, modo, bpp) if d else 0 for d, w in M33A.ventanas(img)]


def filas(v, ancho):
    return [v[f * ancho:(f + 1) * ancho] for f in range(len(v) // ancho)]


def dos_pasadas(img, umbral, modo1, modo2):
    """Dos instancias seguidas: apertura con (EROSION, DILATACION), cierre con (DILATACION, EROSION)."""
    a = filas(morfologia(img, umbral, modo1), len(img[0]))
    return morfologia(a, 127, modo2)


def apertura(img, umbral):
    return dos_pasadas(img, umbral, EROSION, DILATACION)


def cierre(img, umbral):
    return dos_pasadas(img, umbral, DILATACION, EROSION)


def motas(img, p, semilla=33):
    """Ruido impulsivo para la figura y el banco: cada píxel pasa a 0 o a 255 con probabilidad p (mitad y mitad)."""
    rng = random.Random(semilla)
    return [[0 if (u := rng.random()) < p / 2 else 255 if u < p else v for v in fila] for fila in img]
