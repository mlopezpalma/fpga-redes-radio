"""Modelo de referencia del FIR de 11a (bit a bit igual que hls/fir.cpp y que el RTL que genera Vitis HLS).

y[n] = sat16((sum_k h[k]·x[n-k] + 2^14) >> 15), con x y h de 16 bits con signo y estado inicial nulo.
Los coeficientes son un paso bajo de 16 tomas (seno cardinal con ventana de Hamming, corte en fs/8) en Q1.15.
"""
import math

N = 16          # tomas
B = 16          # bits de x, h e y
FRAC = 15       # bits fraccionarios de h (Q1.15)
II = 1          # intervalo de iniciación del RTL generado (ciclos entre dos muestras aceptadas)


def coeficientes(n=N, corte=0.125):
    """Paso bajo por ventana: h[k] = 2·fc·sinc(2·fc·(k − (n−1)/2))·hamming(k), redondeado a Q1.15."""
    h = []
    for k in range(n):
        t = k - (n - 1) / 2
        s = 2 * corte * (math.sin(2 * math.pi * corte * t) / (2 * math.pi * corte * t) if t else 1.0)
        w = 0.54 - 0.46 * math.cos(2 * math.pi * k / (n - 1))
        h.append(s * w)
    g = sum(h)                                  # ganancia unidad en continua
    return [round(v / g * (1 << FRAC)) for v in h]


COEF = coeficientes()


def satura(v, bits=B):
    hi, lo = (1 << (bits - 1)) - 1, -(1 << (bits - 1))
    return max(lo, min(hi, v))


def fir(xs, coef=COEF):
    """Salidas para la secuencia de entrada xs (enteros de 16 bits), empezando con la línea de retardo a cero."""
    linea = [0] * len(coef)
    ys = []
    for x in xs:
        linea = [x] + linea[:-1]
        acc = sum(c * v for c, v in zip(coef, linea))
        ys.append(satura((acc + (1 << (FRAC - 1))) >> FRAC))
    return ys


if __name__ == "__main__":
    from pathlib import Path
    texto = ("// Generado por modelo.py: paso bajo de %d tomas en Q1.15 (no editar)\n" % N
             + "static const coef_t COEF[N] = {\n"
             + "".join("    " + ", ".join(str(c) for c in COEF[i:i + 8]) + ",\n" for i in range(0, N, 8))
             + "};\n")
    (Path(__file__).parent / "hls" / "fir_coef.h").write_text(texto)
    print(COEF, sum(COEF))
