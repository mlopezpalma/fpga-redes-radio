"""Modelo de S6: la cámara y la captura de 33c, la ecualización de 33g, el gaussiano de 33e, la apertura de dos 33f
(erosión y dilatación) y los momentos de 33d.

La escena: un disco poco contrastado sobre un fondo oscuro con ruido, con motas claras de 2 × 2 píxeles. La primera
imagen sale por la tabla identidad (tras el reset): sus niveles no llegan al umbral y 33d no ve nada. La segunda sale
ecualizada con la tabla de la primera: el disco pasa el umbral; el gaussiano baja el ruido del fondo, y la apertura
quita las motas y lo que queda del ruido.
"""
import random
import sys
from functools import lru_cache
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

CAM = modelos.carga("33c-captura-dvp")
ECU = modelos.carga("33g-ecualizacion")
CON = modelos.carga("33e-convolucion")
MOR = modelos.carga("33f-morfologia")
CEN = modelos.carga("33d-centroide")
ANCHO, ALTO = 640, 480
# (centro x, centro y, radio, semilla) de cada imagen; la última solo lleva su primera línea
ESCENAS = ((300, 250, 110, 1), (340, 220, 110, 2), (320, 240, 100, 3))
FONDO, OBJETO, RUIDO, MOTAS = 40, 70, 6, 0.0015   # niveles, ruido uniforme ±RUIDO y motas por píxel
GAUSS = CON.NUCLEOS["gauss"]                       # (pesos, desplazamiento, sesgo)
UMBRAL = 200                                       # el de la erosión (sobre la imagen ecualizada y suavizada)
UMBRAL_BIN = 127                                   # el de la dilatación y el de 33d: la imagen ya es 0 o 255


@lru_cache(maxsize=None)
def imagen(k):
    cx, cy, r, s = ESCENAS[k]
    rng = random.Random(s)
    img = [[min(255, max(0, (OBJETO if (x - cx) ** 2 + (y - cy) ** 2 <= r * r else FONDO)
                         + rng.randrange(-RUIDO, RUIDO + 1))) for x in range(ANCHO)] for y in range(ALTO)]
    for _ in range(int(MOTAS * ANCHO * ALTO)):
        x, y = rng.randrange(ANCHO - 1), rng.randrange(ALTO - 1)
        for dy in (0, 1):
            for dx in (0, 1):
                img[y + dy][x + dx] = 255
    return img if k < len(ESCENAS) - 1 else img[:1]


def ciclos_camara(escenas):
    """(vsync, href, d) en cada ciclo de PCLK: las imágenes por el puerto DVP, una tras otra."""
    out = []
    for k in range(len(escenas)):
        out += CAM.camara(imagen(k), semilla=10 + k)
    return out + [(0, 0, 0)] * 64


def _filas(v):
    return [v[f * ANCHO:(f + 1) * ANCHO] for f in range(len(v) // ANCHO)]


@lru_cache(maxsize=None)
def ecualizadas():
    """Lo que sale de 33g: cada imagen completa por la tabla de la anterior (la primera, por la identidad)."""
    completas = [imagen(k) for k in range(len(ESCENAS) - 1)]
    return [_filas(v) for v in _filas_imagenes(ECU.ecualizacion(completas))]


def _filas_imagenes(v):
    n = ANCHO * ALTO
    return [v[k * n:(k + 1) * n] for k in range(len(v) // n)]


def etapas(k):
    """Cada etapa de la imagen k: ecualizada, suavizada, umbral (sin apertura), erosionada y abierta."""
    e = ecualizadas()[k]
    g = _filas(CON.convolucion(e, *GAUSS))
    u = _filas(MOR.morfologia(g, UMBRAL, MOR.UMBRAL))
    er = _filas(MOR.morfologia(g, UMBRAL, MOR.EROSION))
    ab = _filas(MOR.morfologia(er, UMBRAL_BIN, MOR.DILATACION))
    return {"ecualizada": e, "suavizada": g, "umbral": u, "erosionada": er, "abierta": ab}


def _palabra(m):
    c = lambda v: (v - 1).bit_length()  # noqa: E731
    an = [c(ANCHO * ALTO + 1), c(ANCHO * ALTO * (ANCHO - 1) + 1), c(ANCHO * ALTO * (ALTO - 1) + 1), c(ANCHO), c(ANCHO),
          c(ALTO), c(ALTO)]
    pos = [sum(an[:k]) for k in range(7)]
    return sum(v << pos[k] for k, v in enumerate(m))


def inicial():
    c = lambda v: (v - 1).bit_length()  # noqa: E731
    return (0, 0, 0, (1 << c(ANCHO)) - 1, 0, (1 << c(ALTO)) - 1, 0)


def momentos(k, etapa="abierta"):
    return CEN.momentos(etapas(k)[etapa], UMBRAL_BIN)


def resultados(escenas):
    """Las palabras que van a la DDR: la de la imagen vacía (tras el reset) y la de cada imagen completa."""
    return [_palabra(inicial())] + [_palabra(momentos(k)) for k in range(len(escenas) - 1)]
