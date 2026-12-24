"""Redes de ordenación: listas de comparadores (a, b) que dejan el menor en a.

Python puro (sin Amaranth): lo usan el generador, el modelo, el banco y los
cálculos.
"""


def bitonica(n):
    """Batcher bitónica: mezcla dos mitades, una creciente y otra decreciente."""
    red, k = [], 2
    while k <= n:
        j = k // 2
        while j >= 1:
            for i in range(n):
                l = i ^ j
                if l > i:
                    red.append((i, l) if i & k == 0 else (l, i))
            j //= 2
        k *= 2
    return red


def par_impar(n):
    """Batcher par-impar, recursiva: ordena las dos mitades y las mezcla."""
    def mezcla(lo, hi, r):
        paso = 2 * r
        if paso < hi - lo:
            yield from mezcla(lo, hi, paso)
            yield from mezcla(lo + r, hi, paso)
            yield from ((i, i + r) for i in range(lo + r, hi - r, paso))
        else:
            yield (lo, lo + r)

    def ordena(lo, hi):
        if hi - lo >= 1:
            mitad = lo + (hi - lo) // 2
            yield from ordena(lo, mitad)
            yield from ordena(mitad + 1, hi)
            yield from mezcla(lo, hi, 1)
    return list(ordena(0, n - 1))


def transposicion(n):
    """Transposición par-impar: n capas de vecinos, la red de la burbuja."""
    return [(i, i + 1) for c in range(n) for i in range(c % 2, n - 1, 2)]


REDES = {"bitonica": bitonica, "par_impar": par_impar,
         "transposicion": transposicion}


def capas(red, n):
    """Coloca cada comparador en la primera capa libre de sus dos cables."""
    libre, out = [0] * n, []
    for a, b in red:
        c = max(libre[a], libre[b])
        if c == len(out):
            out.append([])
        out[c].append((a, b))
        libre[a] = libre[b] = c + 1
    return out


def aplica(red, v):
    """La red sobre una lista de valores (la especificación ejecutable)."""
    v = list(v)
    for a, b in red:
        if v[b] < v[a]:
            v[a], v[b] = v[b], v[a]
    return v


def cero_uno(red, n):
    """Principio 0-1: comprueba las 2^n entradas binarias a la vez.

    El bit p de x[i] es el cable i de la entrada número p: min es AND, max es OR.
    """
    todos = (1 << (1 << n)) - 1
    x = [0] * n
    for i in range(n):          # columna i de la tabla de verdad de 2^n filas
        x[i] = sum(1 << p for p in range(1 << n) if p >> i & 1)
    for a, b in red:
        x[a], x[b] = x[a] & x[b], x[a] | x[b]
    # ordenada: cada cable ≤ el siguiente en todas las filas
    return all(x[i] & ~x[i + 1] & todos == 0 for i in range(n - 1))


def cono(red, salidas):
    """Comparadores de los que dependen unas salidas: (necesarios, con una sola
    salida usada). Recorre la red al revés desde los cables pedidos."""
    necesarios, usados, medios = set(salidas), 0, 0
    for a, b in reversed(red):
        if a in necesarios or b in necesarios:
            usados += 1
            medios += not (a in necesarios and b in necesarios)
            necesarios |= {a, b}
    return usados, medios
