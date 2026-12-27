"""Modelo de referencia de la convolución 3×3 programable (bit a bit igual que rtl/convolucion.v).

Reutiliza la ventana y la foto de prueba de hdl/33a-sobel (modelo.py de 33a: convenios de la interfaz).
k[3r + c] pesa el píxel w[3r + c] de la ventana: r = 0 es la línea más antigua y c = 0 la columna más antigua.
  suma = Σ k[i]·w[i];  y = sat_[0, 255]( ((suma + 2^(desp−1)) >> desp) + sesgo ),  con >> aritmético (suelo)
y 0 si la ventana no cae entera en la imagen.
"""
import importlib.util
import random
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[1] / "33a-sobel" / "modelo.py")
M33A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M33A)

LATENCIA = 6   # ciclos de val_e a val_s: 2 de la ventana y 4 de productos, sumas, redondeo y saturación

# (k[0..8], desp, sesgo) de los cuatro filtros del capítulo
NUCLEOS = {
    "media": ([57] * 9, 9, 0),                                  # 57/512 ≈ 1/9: la suma de pesos es 513/512
    "gauss": ([1, 2, 1, 2, 4, 2, 1, 2, 1], 4, 0),               # (1, 2, 1)ᵀ(1, 2, 1)/16
    "realce": ([0, -1, 0, -1, 5, -1, 0, -1, 0], 0, 0),          # x − Laplaciano
    "laplaciano": ([0, 1, 0, 1, -4, 1, 0, 1, 0], 0, 128),       # con sesgo 128: el cero en gris medio
}


def filtra_ventana(w, k, desp, sesgo=0, bpp=8):
    s = sum(a * b for a, b in zip(k, w))
    if desp:
        s += 1 << (desp - 1)
    return min(max((s >> desp) + sesgo, 0), (1 << bpp) - 1)


def convolucion(img, k, desp, sesgo=0, bpp=8):
    """Salida de convolucion.v para cada píxel de entrada, en orden de barrido (0 si la ventana no está dentro)."""
    return [filtra_ventana(w, k, desp, sesgo, bpp) if d else 0 for d, w in M33A.ventanas(img)]


def filtro(img, nombre):
    k, d, s = NUCLEOS[nombre]
    return convolucion(img, k, d, s)


def a_byte(k):
    """Un coeficiente con signo como lo ve el puerto de 8 bits (complemento a dos)."""
    return k & 0xFF


def nucleo_azar(semilla):
    rng = random.Random(semilla)
    return [rng.randrange(-128, 128) for _ in range(9)], rng.randrange(0, 16), rng.randrange(0, 256)
