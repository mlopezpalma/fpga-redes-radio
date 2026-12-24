"""Modelo de referencia del biquad (bit a bit igual que rtl/biquad.v y rtl/biquad.vhd).

Solo enteros de Python: x e y llevan W bits con signo (valor = entero · 2^-(W-1)); los coeficientes,
C bits con FC = C - 2 fraccionarios (valor = entero · 2^-FC, de -2 a 2).
"""
LATENCIA = 3                 # ciclos de val_ent a val_sal
REDONDEO, MAGNITUD = 0, 1    # modo: al más cercano o truncando hacia cero
DEFECTO = dict(W=16, C=18)


def cuantifica(c, C=18):
    """Coeficiente real → entero de C bits con FC = C - 2 fraccionarios (redondeo y saturación)."""
    fc = C - 2
    v = round(c * (1 << fc))
    return max(-(1 << (C - 1)), min((1 << (C - 1)) - 1, v))


def redondea(acc, fc, modo):
    """Quita fc bits a acc: al más cercano (empates hacia arriba) o truncando hacia cero."""
    if modo == MAGNITUD:
        return acc >> fc if acc >= 0 else -((-acc) >> fc)
    return (acc + (1 << (fc - 1))) >> fc


def ajusta(s, w, sat):
    """(y, desbordado): satura o da la vuelta a w bits."""
    lo, hi = -(1 << (w - 1)), (1 << (w - 1)) - 1
    if lo <= s <= hi:
        return s, False
    if sat:
        return (hi if s > 0 else lo), True
    return ((s - lo) % (1 << w)) + lo, True


def biquad(xs, coef, modo=REDONDEO, sat=1, W=16, C=18, estado=(0, 0, 0, 0), re=0):
    """Filtra la lista xs con coef = (b0, b1, b2, a1, a2) enteros. Devuelve [(y, desb), ...].
    estado = (x[-1], x[-2], y[-1], y[-2]); el reset del hardware lo pone a cero.
    re = 1: suma al acumulador 2e[n-1] - e[n-2], el error de redondeo anterior (antes de saturar)."""
    b0, b1, b2, a1, a2 = coef
    x1, x2, y1, y2 = estado
    fc = C - 2
    e1 = e2 = 0
    sal = []
    for x in xs:
        acc = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        if re:
            acc += 2 * e1 - e2
        s = redondea(acc, fc, modo)
        e1, e2 = acc - (s << fc), e1
        y, d = ajusta(s, W, sat)
        sal.append((y, d))
        x2, x1, y2, y1 = x1, x, y1, y
    return sal


def estable(a1, a2, C=18):
    """¿Está (a1, a2), enteros, dentro del triángulo de estabilidad?"""
    u = 1 << (C - 2)
    return abs(a2) < u and abs(a1) < u + a2
