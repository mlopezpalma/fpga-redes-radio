"""Modelo de referencia del maestro I2S de 30a (bit a bit igual que rtl/i2s.v y rtl/i2s.vhd).

Una trama son 64 periodos de bclk: ranura izquierda (lrck = 0) y derecha (lrck = 1), de 32 bits cada una,
con la muestra de W bits arriba, MSB primero, y ceros debajo. En I2S el bit j de la trama sale en el periodo
j + 1: el MSB llega un periodo después del cambio de lrck, y el último bit de la derecha sale en el periodo 0
de la trama siguiente. Uso: python modelo.py → imprime una trama de ejemplo.
"""
W, DIV = 24, 4
PERIODOS = 64          # periodos de bclk por trama


def trama(izq, der, w=W):
    """Los 64 bits de una trama (índice 0 = MSB izquierdo), con izq y der enteros con signo de w bits."""
    def ranura(v):
        v &= (1 << w) - 1
        return [(v >> (w - 1 - k)) & 1 if k < w else 0 for k in range(32)]
    return ranura(izq) + ranura(der)


def serie(muestras, w=W):
    """sd_out en cada periodo de bclk desde el reset: lista de (lrck, bit). muestras = [(izq, der), ...].
    El periodo 0 de cada trama lleva el último bit de la anterior (0 en la primera)."""
    sal, previo = [], 0
    for izq, der in muestras:
        t = trama(izq, der, w)
        sal.append((0, previo))
        sal += [(int(j >= 32), t[j - 1]) for j in range(1, PERIODOS)]
        previo = t[63]
    return sal


def con_signo(v, w):
    return v - (1 << w) if v >> (w - 1) else v


def recibe(bits, w=W):
    """Muestras que el receptor saca de la secuencia de bits de sd_in (un bit por periodo, desde el periodo 0
    de la primera trama). La trama k sale cuando llega su último bit, en el periodo 0 de la k + 1."""
    sal = []
    for k in range(1, (len(bits) - 1) // PERIODOS + 1):
        t = bits[(k - 1) * PERIODOS + 1:k * PERIODOS + 1]     # bits 0…63 de la trama k − 1
        izq = int("".join(map(str, t[:w])), 2)
        der = int("".join(map(str, t[32:32 + w])), 2)
        sal.append((con_signo(izq, w), con_signo(der, w)))
    return sal


if __name__ == "__main__":
    print("".join(str(b) for _, b in serie([(0x7FFFFF, -2)])))
