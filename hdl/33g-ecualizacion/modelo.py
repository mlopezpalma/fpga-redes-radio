"""Modelo de referencia de la ecualización de histograma y la tabla programable (bit a bit igual que
rtl/ecualizacion.v), imagen a imagen.

Cada imagen sale por la tabla activa: y = T[x]. Tras el reset, T(k) = k. En modo 0, al acabar cada imagen de
N = ANCHO·ALTO píxeles la tabla pasa a ser
    T(k) = mín(255, (C(k)·K + 2^(S−1)) >> S),   K = round(255·2^S / N),   C(k) = Σ_{j ≤ k} h(j)
con h el histograma de esa imagen: la ecualización por la función de distribución acumulada (CDF), en coma fija.
En modo 1 la tabla no cambia (la carga el programa: una curva gamma, por ejemplo).
"""
import importlib.util
import math
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[1] / "33a-sobel" / "modelo.py")
M33A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M33A)

LATENCIA = 2      # ciclos de val_e a val_s
S = 24            # bits fraccionarios de K
RECORRIDO = 260   # ciclos sin admitir píxeles tras el último de cada imagen (256 casillas y 4 de segmentación)


def k_escala(n, s=S):
    return ((255 << s) + n // 2) // n


def histograma(img):
    h = [0] * 256
    for fila in img:
        for v in fila:
            h[v] += 1
    return h


def tabla_ecualiza(img, s=S):
    """La tabla que sale del histograma de img (la de la imagen siguiente)."""
    n = len(img) * len(img[0])
    k, c, t = k_escala(n, s), 0, []
    for hk in histograma(img):
        c += hk
        t.append(min(255, (c * k + (1 << (s - 1))) >> s))
    return t


def ecualizacion(imagenes, modo=0, tabla=None):
    """Salida de ecualizacion.v, píxel a píxel, para una lista de imágenes completas seguidas tras el reset. tabla:
    la que carga el programa en modo 1 antes de la primera imagen (si no, la identidad)."""
    t = list(tabla) if tabla is not None else list(range(256))
    out = []
    for img in imagenes:
        out += [t[v] for fila in img for v in fila]
        if modo == 0:
            t = tabla_ecualiza(img)
    return out


def gamma(g):
    """Curva gamma de 8 bits: T(k) = round(255 · (k/255)^g)."""
    return [round(255 * (k / 255) ** g) for k in range(256)]


def bajo_contraste(img, lo=70, hi=150):
    """La foto comprimida a [lo, hi]: la imagen de prueba de la ecualización (una escena mal expuesta)."""
    return [[lo + (v * (hi - lo) + 127) // 255 for v in fila] for fila in img]
