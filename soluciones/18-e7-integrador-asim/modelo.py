"""Modelo de 18.7: integrador con saturación asimétrica en [-2^(A-1), 2^(A-1) - 1], en enteros."""
W, A = 16, 20
MAXV, MINV = (1 << (A - 1)) - 1, -(1 << (A - 1))


def integrador(entradas, W=W, A=A):
    """entradas: (rst, x_val, resta, x) por ciclo. Devuelve (y, sat) tras cada flanco."""
    mx, mn = (1 << (A - 1)) - 1, -(1 << (A - 1))
    y, sat, sal = 0, 0, []
    for rst, val, resta, x in entradas:
        if rst:
            y, sat = 0, 0
        elif val:
            s = y - x if resta else y + x
            y, sat = min(max(s, mn), mx), int(s > mx or s < mn)
        sal.append((y, sat))
    return sal
