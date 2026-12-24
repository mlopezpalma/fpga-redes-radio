"""Modelo de referencia del correlador por bloques 16a (bit a bit igual que rtl/correlador.v y .vhd).

El patrón es un chirp de N muestras: c[k] = redondeo(A·cos(π·k²/N)), con redondeo floor(v + ½).
Uso: python modelo.py  → escribe rtl/coef.hex (dos cifras hexadecimales en complemento a dos por línea).
"""
import math

N, LN, B, A = 64, 6, 8, 120
W = 2 * B + LN          # bits del acumulador: el producto de dos de B bits y log2(N) de crecimiento
LATENCIA = 3            # ciclos desde la última muestra válida del bloque hasta «listo»


def coeficientes(n=N, a=A):
    return [math.floor(a * math.cos(math.pi * k * k / n) + 0.5) for k in range(n)]


def bloques(xs, c=None):
    """Suma Σ c[k]·x[k] de cada bloque completo de N muestras válidas (enteros exactos)."""
    c = c or coeficientes()
    return [sum(ci * xi for ci, xi in zip(c, xs[i:i + len(c)])) for i in range(0, len(xs) - len(c) + 1, len(c))]


def lfsr8(n, semilla=0xACE1):
    """Muestras de ruido como las del top de la placa: el byte bajo de un LFSR de Galois de 16 bits
    (x^16 + x^14 + x^13 + x^11 + 1), leído con signo, un desplazamiento por muestra."""
    s, out = semilla, []
    for _ in range(n):
        lsb = s & 1
        s >>= 1
        if lsb:
            s ^= 0xB400
        v = s & 0xFF
        out.append(v - 256 if v >= 128 else v)
    return out


if __name__ == "__main__":
    from pathlib import Path
    texto = "".join(f"{v & 0xFF:02x}\n" for v in coeficientes())
    for d in (Path(__file__).parent / "rtl", Path(__file__).parent / "placas"):
        (d / "coef.hex").write_text(texto)
