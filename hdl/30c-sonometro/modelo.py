"""Modelo de referencia del sonómetro de 30c (bit a bit igual que rtl/sonometro.v).

Suma x² en ventanas de 2^K muestras y da el nivel en dBFS (0 dBFS = seno de fondo de escala), en dieciseisavos
de dB: nivel = 10·log10(2)·(log2 S − (K + 2W − 3)). El log2 se hace con el uno más alto (parte entera e) y una
tabla de 2^T entradas, leída en el centro de cada intervalo, con F bits fraccionarios.
Uso: python modelo.py → escribe rtl/log2_tabla.hex y la imprime.
"""
import math
from pathlib import Path

W, K, T, F = 16, 12, 6, 8
S = 16                                   # bits fraccionarios de la constante C
C = round(10 * math.log10(2) * 16 * 2 ** S / 2 ** F)    # 10·log10(2) en 1/16 dB por unidad de log2
LATENCIA = 5


def tabla(t=T, f=F):
    """log2(1 + (i + ½)/2^t) con f bits fraccionarios, para i = 0 … 2^t − 1."""
    return [round(2 ** f * math.log2(1 + (i + 0.5) / 2 ** t)) for i in range(2 ** t)]


def log2_fijo(s, w=W, k=K, t=T, f=F):
    """log2(s) en coma fija con f bits: e·2^f + tabla[m], con e la posición del uno más alto y m los t bits
    siguientes. s = 0 da e = 0 y m = 0."""
    a = 2 * w + k
    e = s.bit_length() - 1 if s else 0
    norm = (s << (a - 1 - e)) & ((1 << a) - 1) if s else 0
    m = (norm >> (a - 1 - t)) & ((1 << t) - 1)
    return (e << f) + tabla(t, f)[m]


def nivel_ventana(s, w=W, k=K, t=T, f=F):
    """Nivel en 1/16 dB de la suma s de una ventana."""
    lr = log2_fijo(s, w, k, t, f) - ((k + 2 * w - 3) << f)
    return (lr * C + (1 << (S - 1))) >> S      # >> de Python: suelo, como >>> del HDL


def niveles(xs, w=W, k=K, t=T, f=F):
    """Un nivel por cada ventana completa de 2^k muestras."""
    n = 1 << k
    return [nivel_ventana(sum(x * x for x in xs[i:i + n]), w, k, t, f) for i in range(0, len(xs) - n + 1, n)]


def dbfs(xs, w=W):
    """Nivel exacto en dBFS (float) de una lista de muestras."""
    ms = sum(x * x for x in xs) / len(xs)
    return 10 * math.log10(ms / 2 ** (2 * w - 3)) if ms else float("-inf")


if __name__ == "__main__":
    tab = tabla()
    (Path(__file__).parent / "rtl" / "log2_tabla.hex").write_text("".join(f"{v:02x}\n" for v in tab))
    print("C =", C, " tabla:", tab)
