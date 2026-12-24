"""Modelo de 39-e9-tiempo-muerto: (alto, bajo) en cada ciclo, igual que el HDL."""
D = 50


def tiempo_muerto(entrada, d=D):
    p, n, out = 0, 0, []
    for x in entrada:
        if x != p:
            n = 0
        elif n != d:
            n += 1
        p = x
        out.append((int(p and n == d), int((not p) and n == d)))
    return out
