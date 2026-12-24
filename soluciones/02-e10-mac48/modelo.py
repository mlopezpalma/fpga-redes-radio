"""El producto más grande, (−2¹⁷)² = 2³⁴, sumado MMAX veces: es lo máximo que cabe en 48 bits."""
LATENCIA = 3   # ciclos de la entrada (a, b) a la salida acc


def envuelve(v, bits):
    """Complemento a dos de `bits` bits: lo que guarda un registro que desborda."""
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def mac(entradas, ACC=48):
    """entradas: lista de (en, clr, a, b) por ciclo. Devuelve (acc, val) tras cada ciclo + LATENCIA - 1,
    es decir, la salida que se ve LATENCIA ciclos después de presentar cada entrada."""
    acc, salida = 0, []
    for en, clr, a, b in entradas:
        if en:
            acc = envuelve((0 if clr else acc) + a * b, ACC)
        salida.append((acc, int(bool(en))))
    return salida


def producto_escalar(x, y):
    return sum(a * b for a, b in zip(x, y))
