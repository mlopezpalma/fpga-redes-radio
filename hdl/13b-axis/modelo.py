"""Modelo de referencia de 13b-axis: la ganancia con saturación (bit a bit) y el caudal teórico."""
W, SH = 16, 8


def ganancia(x, g, w=W, sh=SH):
    """y = sat((x·g) >> sh), con desplazamiento aritmético (redondeo hacia −∞)."""
    d = (x * g) >> sh
    maxv = (1 << (w - 1)) - 1
    return max(-maxv - 1, min(maxv, d))


def caudal_espera(p, q):
    """MODO 0: fuente que crea un dato con probabilidad p (y lo mantiene) y destino con READY de probabilidad q.
    Teoría de renovación: lleno 1/q ciclos de media, vacío 1 ciclo más la espera de la fuente."""
    no_pendiente = q * (1 - p) ** 2 / (p + q - p * q)
    return 1 / (1 / q + 1 + no_pendiente / p)


def caudal_ideal(p, q):
    """MODO 1 y 2 con la fuente siempre dispuesta (p = 1): manda el destino."""
    return q if p == 1 else None
