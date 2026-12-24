"""Modelo de referencia de producto_q (bit a bit igual que rtl/producto_q.v y .vhd)."""

LATENCIA = 2   # ciclos de la entrada a la salida


def redondea_par(p, d):
    """Divide p entre 2^d redondeando al más cercano y, en el empate, al par (fixed_round)."""
    if d == 0:
        return p
    q, r = p >> d, p & ((1 << d) - 1)
    mitad = 1 << (d - 1)
    if r > mitad or (r == mitad and q & 1):
        q += 1
    return q


def trunca(p, d):
    """Suelo de p / 2^d (fixed_truncate)."""
    return p >> d


def satura(q, w):
    return max(-(1 << (w - 1)), min((1 << (w - 1)) - 1, q))


def producto(a, b, W=16, F=15, redondeo=redondea_par):
    """y = satura(redondeo(a·b / 2^F)); a, b e y son enteros de W bits con signo."""
    return satura(redondeo(a * b, F), W)
