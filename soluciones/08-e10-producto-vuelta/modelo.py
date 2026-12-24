"""Modelo del ejercicio 10: redondeo al par, vuelta y aviso de desbordamiento."""
LATENCIA = 2


def redondea_par(p, d):
    q, r = p >> d, p & ((1 << d) - 1)
    mitad = 1 << (d - 1)
    return q + (r > mitad or (r == mitad and q & 1))


def producto(a, b, W=16, F=15):
    """Devuelve (y, desb)."""
    q = redondea_par(a * b, F)
    y = (q + (1 << (W - 1))) % (1 << W) - (1 << (W - 1))
    return y, int(y != q)
