"""Modelo del ejercicio 10: sonómetro de 30c con nivel de pico (bit a bit igual que rtl/sonometro_pico.v)."""
import math

W, K, T, F, S = 16, 12, 6, 8, 16
C = round(10 * math.log10(2) * 16 * 2 ** S / 2 ** F)


def tabla(t=T, f=F):
    return [round(2 ** f * math.log2(1 + (i + 0.5) / 2 ** t)) for i in range(2 ** t)]


def a_db(s, ofs, a=2 * W + K):
    e = s.bit_length() - 1 if s else 0
    norm = (s << (a - 1 - e)) & ((1 << a) - 1) if s else 0
    m = (norm >> (a - 1 - T)) & ((1 << T) - 1)
    lr = (e << F) + tabla()[m] - (ofs << F)
    return (lr * C + (1 << (S - 1))) >> S


def niveles(xs, w=W, k=K):
    """[(nivel, pico)] por ventana de 2^k muestras, en 1/16 dB."""
    n = 1 << k
    sal = []
    for i in range(0, len(xs) - n + 1, n):
        v = xs[i:i + n]
        sal.append((a_db(sum(x * x for x in v), k + 2 * w - 3), a_db(max(x * x for x in v), 2 * w - 3)))
    return sal
