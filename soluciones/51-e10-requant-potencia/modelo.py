"""Modelo bit a bit de la solución 46.10: neurona de 51a con M = 2^-desp."""
LATENCIA = 4


def neurona(xs, ws, b, desp, BX=8):
    acc = b + sum(int(x) * int(w) for x, w in zip(xs, ws))
    t = acc >> (desp - 1)
    return min(max((t + 1) >> 1, 0), (1 << BX) - 1)
