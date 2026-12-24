"""Modelo del MAC de la solución 9: suma exacta y un solo redondeo convergente con saturación."""
LATENCIA = 3


def mac(pares, W=16, FO=15):
    """pares: lista de (a, b) enteros Q1.(W-1). Devuelve (y, desbordado)."""
    k = 2 * (W - 1) - FO
    t = sum(a * b for a, b in pares)
    medio = 1 << (k - 1)
    s = (t + medio - 1 + ((t >> k) & 1)) >> k
    lo, hi = -(1 << (W - 1)), (1 << (W - 1)) - 1
    if lo <= s <= hi:
        return s, False
    return (hi if s > 0 else lo), True


def mac_redondeando_cada_uno(pares, W=16, FO=15):
    """Lo mismo redondeando cada producto antes de sumar (para comparar el error)."""
    k = 2 * (W - 1) - FO
    medio = 1 << (k - 1)
    return sum((a * b + medio - 1 + (((a * b) >> k) & 1)) >> k for a, b in pares)
