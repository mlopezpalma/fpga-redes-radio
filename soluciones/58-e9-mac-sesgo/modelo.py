"""Modelo bit a bit de 58-e9-mac-sesgo (58a con sesgo)

Una activación a (con signo, 8 bits) multiplica a la vez dos pesos w1 y w2 de dos
canales de salida, empaquetados en una palabra de 27 bits:
    k = w1·2^18 + w2                    (el presumador del DSP48E2)
    p = k·a = (w1·a)·2^18 + w2·a         (un producto de 27 × 8 bits)
El DSP acumula grupos de hasta G = 7 productos sin que la parte baja desborde:
    P = S1·2^18 + S2,  S2 = P[17:0] con signo,  S1 = P[35:18] + P[17]
Cada grupo se suma a dos acumuladores anchos (WA bits). Al final del producto
escalar se requantiza por potencia de dos, con redondeo hacia +∞ en el medio:
    r = floor((acc + 2^(d-1)) / 2^d),  y = sat(r, -128, 127),  y = max(y, 0) con relu
Los >> son aritméticos (enteros de Python).
"""
LATENCIA = 5          # ciclos desde el último trío (a, w1, w2) hasta y con val_sal
D = 18                # desplazamiento de w1 dentro de la palabra empaquetada
G = 7                 # productos por grupo del acumulador del DSP


def anchura_acumulador(NLOG=10):
    """Bits de acc: 2^NLOG productos de 8 × 8 con signo y un sesgo del mismo orden."""
    return 17 + NLOG


def empaqueta(w1, w2):
    return (w1 << D) + w2


def separa(P):
    """(S1, S2) de la suma empaquetada P, con la corrección del préstamo."""
    lo = P & ((1 << D) - 1)
    s2 = lo - (1 << D) if lo >> (D - 1) else lo
    s1 = (P >> D) + (lo >> (D - 1))
    return s1, s2


def separa_ingenua(P):
    """Sin corrección: la parte alta pierde 1 cuando la baja es negativa."""
    lo = P & ((1 << D) - 1)
    s2 = lo - (1 << D) if lo >> (D - 1) else lo
    return P >> D, s2


def grupo_max(bits=D):
    """Productos que caben en la parte baja: n·2^14 ≤ 2^(bits-1) - 1."""
    return ((1 << (bits - 1)) - 1) // (1 << 14)


def requant(acc, d, relu):
    r = (acc + ((1 << (d - 1)) if d else 0)) >> d
    r = min(max(r, -128), 127)
    return max(r, 0) if relu else r


def escalar_empaquetado(as_, w1s, w2s, g=G):
    """Los dos productos escalares hechos como el hardware: grupos de g en P."""
    acc1 = acc2 = 0
    for i in range(0, len(as_), g):
        P = sum(empaqueta(w1, w2) * a for a, w1, w2 in
                zip(as_[i:i + g], w1s[i:i + g], w2s[i:i + g]))
        s1, s2 = separa(P)
        acc1, acc2 = acc1 + s1, acc2 + s2
    return acc1, acc2


def mac_doble(as_, w1s, w2s, d, relu, b1=0, b2=0):
    """Salida del circuito para un producto escalar: (y1, y2, acc1, acc2)."""
    acc1, acc2 = escalar_empaquetado(as_, w1s, w2s)
    acc1, acc2 = acc1 + b1, acc2 + b2
    return requant(acc1, d, relu), requant(acc2, d, relu), acc1, acc2


if __name__ == "__main__":
    import random
    rng = random.Random(52)
    assert grupo_max() == G
    for _ in range(2000):
        n = rng.randrange(1, 300)
        a = [rng.randrange(-128, 128) for _ in range(n)]
        w1 = [rng.randrange(-128, 128) for _ in range(n)]
        w2 = [rng.randrange(-128, 128) for _ in range(n)]
        e1 = sum(x * y for x, y in zip(a, w1))
        e2 = sum(x * y for x, y in zip(a, w2))
        assert escalar_empaquetado(a, w1, w2) == (e1, e2)
    # con 8 productos extremos la parte baja desborda
    P = 8 * empaqueta(-128, -128) * -128
    assert separa(P) != (8 * 16384, 8 * 16384)
    print("modelo de 58a: empaquetado exacto con G =", G)
