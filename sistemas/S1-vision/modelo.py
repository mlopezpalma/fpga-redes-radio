"""Modelo de S1: la cámara y la captura de 33c, la mediana de 33b, el Sobel de 33a y los momentos de 33d."""
import sys
from functools import lru_cache
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

CAM = modelos.carga("33c-captura-dvp")
MED = modelos.carga("33b-mediana")
SOB = modelos.carga("33a-sobel")
CEN = modelos.carga("33d-centroide")
ANCHO, ALTO = 640, 480
# (centro x, centro y, radio, semilla) de cada imagen; la última solo lleva su primera línea
ESCENAS = ((200, 300, 40, 1), (420, 150, 30, 2), (320, 240, 20, 3))
P_IMPULSO = 0.02


@lru_cache(maxsize=None)
def imagen(k):
    cx, cy, r, s = ESCENAS[k]
    img = CEN.escena(cx, cy, radio=r, ancho=ANCHO, alto=ALTO, fondo=20, ruido=4, semilla=s)
    img = MED.sal_y_pimienta(img, P_IMPULSO, semilla=s)
    return img if k < len(ESCENAS) - 1 else img[:1]


def ciclos_camara(escenas):
    """(vsync, href, d) en cada ciclo de PCLK: las imágenes por el puerto DVP, una tras otra."""
    out = []
    for k in range(len(escenas)):
        out += CAM.camara(imagen(k), semilla=10 + k)
    return out + [(0, 0, 0)] * 64


def _filas(v):
    return [v[f * ANCHO:(f + 1) * ANCHO] for f in range(len(v) // ANCHO)]


def bordes(k):
    """Lo que entra en 33d: Sobel de la mediana de la luminancia de la imagen k."""
    return _filas(SOB.sobel(_filas(MED.mediana(imagen(k)))))


def _palabra(m):
    c = lambda v: (v - 1).bit_length()  # noqa: E731
    an = [c(ANCHO * ALTO + 1), c(ANCHO * ALTO * (ANCHO - 1) + 1), c(ANCHO * ALTO * (ALTO - 1) + 1), c(ANCHO), c(ANCHO),
          c(ALTO), c(ALTO)]
    pos = [sum(an[:k]) for k in range(7)]
    return sum(v << pos[k] for k, v in enumerate(m))


def inicial():
    c = lambda v: (v - 1).bit_length()  # noqa: E731
    return (0, 0, 0, (1 << c(ANCHO)) - 1, 0, (1 << c(ALTO)) - 1, 0)


def momentos(k, umbral):
    return CEN.momentos(bordes(k), umbral)


def resultados(escenas, umbral):
    """Las palabras que van a la DDR: la de la imagen vacía (tras el reset) y la de cada imagen completa."""
    return [_palabra(inicial())] + [_palabra(momentos(k, umbral)) for k in range(len(escenas) - 1)]
