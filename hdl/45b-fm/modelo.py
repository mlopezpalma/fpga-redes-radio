"""Modelo de referencia de 45b-fm: discriminador de FM por arcotangente y deénfasis.

Bit a bit igual que rtl/fm_discriminador.v. La fase de cada muestra IQ sale del
CORDIC en modo vectorización de soluciones/43-e10-cordic-vector (se importa su
modelo, no se copia). La diferencia de fases en W bits, que desborda igual que
un ángulo binario, es la frecuencia instantánea: 2^W equivale a fs. Después, un
deénfasis de un polo, acc += α·(d·2^F - acc), con α = 1 - exp(-1/(fs·τ)) en Q0.16.
"""
import importlib.util
import math
from pathlib import Path

W, F = 16, 8
FS, TAU = 240_000, 50e-6          # muestras IQ por segundo; deénfasis europeo


def alfa_q16(fs=FS, tau=TAU):
    return round((1 - math.exp(-1 / (fs * tau))) * (1 << 16))


ALFA = alfa_q16()                  # 5240 con 240 kS/s y 50 µs

_ruta = Path(__file__).resolve().parents[2] / "soluciones" / "43-e10-cordic-vector" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_cordic_vector", _ruta)
CV = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(CV)


def latencia():
    return CV.latencia() + 3       # CORDIC + diferencia + deénfasis + salida


def envuelve(v, w=W):
    return (v + (1 << (w - 1))) % (1 << w) - (1 << (w - 1))


def fm(muestras, f=F, alfa=ALFA):
    """Lista de (frec, audio, modulo) para una lista de (i, q)."""
    zprev, acc, sal = 0, 0, []
    for i, q in muestras:
        modulo, z = CV.vector(i, q)
        d = envuelve(z - zprev)
        zprev = z
        e = (d << f) - acc
        acc += (e * alfa + (1 << 15)) >> 16
        sal.append((d, (acc + (1 << (f - 1))) >> f, modulo))
    return sal
