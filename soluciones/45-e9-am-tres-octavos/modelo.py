"""Modelo del ejercicio 40.9: envolvente max + 3·min/8 y el mismo bloqueador de 45a.

Bit a bit igual que rtl/am_tres_octavos.v. Solo cambia la envolvente; el
bloqueador de continua es el de hdl/45a-am/modelo.py, escrito igual.
"""
W, K, F = 16, 10, 8
COTA = (1 + (3 / 8) ** 2) ** 0.5       # máximo de la razón: en tan θ = 3/8
COTA_INF = (1 + 3 / 8) / 2 ** 0.5      # mínimo: en θ = 45°


def latencia():
    return 4


def envolvente(i, q):
    ai, aq = abs(i), abs(q)
    mx, mn = max(ai, aq), min(ai, aq)
    return mx + ((3 * mn) >> 3)


def am(muestras, k=K, f=F):
    v, e1, sal = 0, 0, []
    for i, q in muestras:
        e = envolvente(i, q)
        v = v - (v >> k) + ((e - e1) << f)
        e1 = e
        sal.append((e, (v + (1 << (f - 1))) >> f))
    return sal
