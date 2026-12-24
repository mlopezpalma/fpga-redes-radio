"""Modelo del umbral y de los momentos de una imagen para seguir un objeto (bit a bit igual que rtl/centroide.v).

Por cada imagen: N = número de píxeles con pix > umbral, Sx = Σx, Sy = Σy y la caja (xmin, xmax, ymin, ymax).
El centroide es (Sx/N, Sy/N); lo divide el procesador o un divisor secuencial (ejercicio).
Los resultados de una imagen salen con el sof de la siguiente (listo = 1 un ciclo).
"""
import math
import random


def momentos(img, umbral):
    """(N, Sx, Sy, xmin, xmax, ymin, ymax) de una imagen; sin objeto, la caja vale (máx, 0, máx, 0)."""
    alto, ancho = len(img), len(img[0])
    n = sx = sy = 0
    xmin, xmax = (1 << max(1, (ancho - 1).bit_length())) - 1, 0
    ymin, ymax = (1 << max(1, (alto - 1).bit_length())) - 1, 0
    for y, fila in enumerate(img):
        for x, p in enumerate(fila):
            if p > umbral:
                n, sx, sy = n + 1, sx + x, sy + y
                xmin, xmax, ymin, ymax = min(xmin, x), max(xmax, x), min(ymin, y), max(ymax, y)
    return n, sx, sy, xmin, xmax, ymin, ymax


def escena(cx, cy, radio=9, ancho=160, alto=120, fondo=60, ruido=25, brillo=230, semilla=0):
    """Un disco claro en (cx, cy) sobre un fondo con ruido uniforme: imagen de enteros de 8 bits."""
    rng = random.Random(semilla)
    return [[brillo if (x - cx) ** 2 + (y - cy) ** 2 <= radio ** 2
             else min(255, max(0, fondo + rng.randrange(-ruido, ruido + 1)))
             for x in range(ancho)] for y in range(alto)]


def trayectoria(k, n=8, ancho=160, alto=120):
    """Posición del disco en la imagen k de n, con decimales: media vuelta de una elipse."""
    a = math.pi * k / (n - 1)
    return ancho / 2 - 55 * math.cos(a) + 0.3, alto / 2 - 35 * math.sin(a) + 0.2
