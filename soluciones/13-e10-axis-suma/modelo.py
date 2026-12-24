"""Modelo del ejercicio 13.10: la suma de cada paquete, con 32 bits y complemento a dos."""


def sumas(muestras, ultimos):
    res, acc = [], 0
    for x, u in zip(muestras, ultimos):
        acc += x
        if u:
            v = acc & 0xFFFF_FFFF
            res.append(v - (1 << 32) if v >> 31 else v)
            acc = 0
    return res
