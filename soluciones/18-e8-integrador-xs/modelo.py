"""Modelo de 18.8: el integrador de 18a con ±x registrado; y responde a x_val dos flancos después."""
W, A = 16, 20
LIM = (1 << (A - 1)) - 1


def integrador(entradas, W=W, A=A):
    """entradas: (rst, x_val, resta, x) por ciclo. Devuelve (y, sat) tras cada flanco."""
    lim = (1 << (A - 1)) - 1
    y, sat, v1, xs, sal = 0, 0, 0, 0, []
    for rst, val, resta, x in entradas:
        if rst:
            y, sat, v1 = 0, 0, 0
        else:
            if v1:
                s = y + xs
                y, sat = min(max(s, -lim), lim), int(abs(s) > lim)
            v1 = val
        xs = -x if resta else x               # xs_r no tiene reset
        sal.append((y, sat))
    return sal
