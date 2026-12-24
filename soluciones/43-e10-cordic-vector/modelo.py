"""Modelo del CORDIC en modo vectorización (ejercicio 38.10), bit a bit."""
import math

W, ITER, G = 16, 16, 4


def atan_w(i, w):
    a = round(math.atan(2.0 ** -i) * 2 ** 32 / (2 * math.pi))
    return (a + (1 << (31 - w))) >> (32 - w)


def latencia(iter_=ITER):
    return iter_ + 2


def ganancia(iter_=ITER):
    return math.prod(math.sqrt(1 + 2.0 ** (-2 * i)) for i in range(iter_))


def vector(x, y, w=W, iter_=ITER, g=G):
    """(módulo·G_n, fase) de (x, y): la fase es un ángulo binario de w bits."""
    zw = w + g
    x, y = x << g, y << g
    z = 0
    if x < 0:                                    # gira π
        x, y, z = -x, -y, -(1 << (zw - 1))
    for i in range(iter_):
        a = atan_w(i, zw)
        if y < 0:
            x, y, z = x - (y >> i), y + (x >> i), z - a
        else:
            x, y, z = x + (y >> i), y - (x >> i), z + a
        z = (z + (1 << (zw - 1))) % (1 << zw) - (1 << (zw - 1))   # z de zw bits
    medio = 1 << (g - 1)
    zs = ((z + medio) >> g)
    zs = (zs + (1 << (w - 1))) % (1 << w) - (1 << (w - 1))       # z_sal de w bits
    return (x + medio) >> g, zs
