"""Modelo de referencia de 30b-pdm: micrófono PDM a PCM con el CIC de 29a (bit a bit igual que rtl/pdm_pcm.v).

Cada bit del micrófono entra al CIC como +1 o −1 (2 bits con signo). El CIC es el de hdl/29a-cic: se importa
su modelo, no se copia. También genera el tren PDM de prueba con un modulador sigma-delta de 2.º orden, como
el que lleva dentro el micrófono (estímulo del banco, no hardware).
Uso: python modelo.py → bits de los registros del CIC y fondo de escala de la salida.
"""
import importlib.util
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_spec = importlib.util.spec_from_file_location(
    "modelo_29a_cic", Path(__file__).resolve().parents[1] / "29a-cic" / "modelo.py")
CIC = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(CIC)

DIVP, R, N, WOUT = 4, 64, 4, 16
WIN = 2                                  # +1 y −1 caben en 2 bits con signo


def pcm(bits, r=R, n=N, wout=WOUT):
    """Muestras PCM que da el hardware para la lista de bits PDM (el primero es el que se lee al soltar el reset)."""
    return CIC.cic([1 if b else -1 for b in bits], r=r, n=n, m=1, win=WIN, wout=wout)


def sigma_delta2(u):
    """Tren PDM (0/1) de un modulador sigma-delta de 2.º orden para la señal u (|u| < 1, floats)."""
    i1 = i2 = 0.0
    bits = []
    for v in u:
        y = 1.0 if i2 >= 0 else -1.0
        i1 += v - y
        i2 += i1 - y
        bits.append(1 if y > 0 else 0)
    return bits


def tono(n, f, a, fs=1.0):
    """n muestras de a·sen(2π f t), con f en las mismas unidades que fs."""
    return [a * math.sin(2 * math.pi * f * k / fs) for k in range(n)]


def fondo_escala(r=R, n=N, wout=WOUT):
    """Salida para un tren de unos: la ganancia (R·M)^N desplazada a los WOUT bits altos."""
    b = CIC.bits(r, n, 1, WIN)
    return (r ** n) >> (b - wout)


if __name__ == "__main__":
    print("B =", CIC.bits(R, N, 1, WIN), " fondo de escala =", fondo_escala())
