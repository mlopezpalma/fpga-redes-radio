"""Modelo de referencia de 18a-integrador: integrador con suma o resta y saturación simétrica, en enteros.

Es la especificación del capítulo 18 (y el prompt del banco que escribe la IA). En cada flanco con x_val:
    s   = y + x        (resta = 0)     o     s = y - x     (resta = 1)
    y  <- min(max(s, -LIM), LIM),  LIM = 2^(A-1) - 1
    sat <- 1 si s estaba fuera de [-LIM, LIM], si no 0
Sin x_val, y y sat no cambian. Latencia 1: y es el propio acumulador.
rst (síncrono) pone y = 0 y sat = 0. x tiene W bits con signo: -x de x = -2^(W-1) es 2^(W-1),
que no cabe en W bits.
"""
W, A = 16, 20
LIM = (1 << (A - 1)) - 1
LATENCIA = 1


def integrador(entradas, W=W, A=A):
    """entradas: (rst, x_val, resta, x) por ciclo. Devuelve (y, sat) tras cada flanco."""
    lim = (1 << (A - 1)) - 1
    y, sat, sal = 0, 0, []
    for rst, val, resta, x in entradas:
        assert -(1 << (W - 1)) <= x < (1 << (W - 1))
        if rst:
            y, sat = 0, 0
        elif val:
            s = y - x if resta else y + x
            y, sat = min(max(s, -lim), lim), int(abs(s) > lim)
        sal.append((y, sat))
    return sal


def integrador_fallo(entradas, W=W, A=A):
    """La variante con el fallo: -x se calcula en W bits (con x = -2^(W-1) vuelve a dar -2^(W-1))."""
    mn = -(1 << (W - 1))
    conv = [(r, v, 0, ((mn if x == mn else -x) if s else x)) for r, v, s, x in entradas]
    return integrador(conv, W, A)
