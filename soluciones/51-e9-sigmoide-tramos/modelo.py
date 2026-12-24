"""Modelo bit a bit de la sigmoide por tramos lineales (solución 46.9).

Entrada a: Q4.8 con signo de 12 bits, x = a/256 en [−8, 8). L = 16 tramos de anchura 1.
Tabla: c[k] = round(2^16·σ(k − 8)), k = 0..16; d[k] = c[k+1] − c[k].
    k = (a + 2048) >> 8,  f = a & 255
    v = c[k] + (d[k]·f >> 8)                    (16 bits de fracción)
    y = min((v + 128) >> 8, 255)                (σ en unidades de 1/256)
"""
import math
from pathlib import Path

LATENCIA = 3


def tabla():
    c = [round(65536 / (1 + math.exp(-(k - 8)))) for k in range(17)]
    return c[:16], [c[k + 1] - c[k] for k in range(16)]


def sigmoide(a):
    c, d = tabla()
    k, f = (a + 2048) >> 8, a & 255
    v = c[k] + ((d[k] * f) >> 8)
    return min((v + 128) >> 8, 255)


if __name__ == "__main__":
    c, d = tabla()
    rtl = Path(__file__).resolve().parent / "rtl"
    (rtl / "base.hex").write_text("".join(f"{v:05x}\n" for v in c))
    (rtl / "pendiente.hex").write_text("".join(f"{v:04x}\n" for v in d))
