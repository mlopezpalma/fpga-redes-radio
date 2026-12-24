"""Modelo de la solución 9 del capítulo 16: correlador con coeficientes ±1 (el signo del chirp de 16a).

Uso: python modelo.py → escribe rtl/signo.hex (un 1 por coeficiente negativo).
"""
import math

N, LN, B, A = 64, 6, 8, 120
W = B + LN + 1          # |y| ≤ N·2^(B−1): B − 1 + LN bits de módulo y el signo, y uno más por −(−128)
LATENCIA = 3


def signos(n=N, a=A):
    """1 si el coeficiente del chirp de 16a es negativo, 0 si no."""
    return [int(math.floor(a * math.cos(math.pi * k * k / n) + 0.5) < 0) for k in range(n)]


def bloques(xs):
    s = signos()
    return [sum(-xi if si else xi for si, xi in zip(s, xs[i:i + N])) for i in range(0, len(xs) - N + 1, N)]


if __name__ == "__main__":
    from pathlib import Path
    (Path(__file__).parent / "rtl" / "signo.hex").write_text("".join(f"{v}\n" for v in signos()))
