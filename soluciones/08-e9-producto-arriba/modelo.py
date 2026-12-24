"""Modelo del ejercicio 8.9: producto_q con redondeo hacia arriba (bit a bit igual que rtl/)."""
LATENCIA = 2


def satura(q, w):
    return max(-(1 << (w - 1)), min((1 << (w - 1)) - 1, q))


def producto(a, b, W=16, F=15):
    return satura((a * b + (1 << (F - 1))) >> F, W)
