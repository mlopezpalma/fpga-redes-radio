"""Modelo del sigma-delta con dither de 25-e10, bit a bit igual que rtl/sd_dither.v."""


def envuelve(v, bits):
    m = 1 << bits
    return ((v + (m >> 1)) % m) - (m >> 1)


def sd_dither(x, W=16, G=5, DB=17):
    fs, bi = 1 << (W - 1), W + G
    w1, lfsr, y = 0, 1, []
    for xn in x:
        d = (lfsr & ((1 << DB) - 1)) - (1 << (DB - 1))
        yn = 1 if envuelve(w1 + d, bi) >= 0 else 0
        v = fs if yn else -fs
        y.append(yn)
        w1 = envuelve(w1 + int(xn) - v, bi)
        lfsr = (lfsr >> 1) ^ (0x80200003 if lfsr & 1 else 0)
    return y
