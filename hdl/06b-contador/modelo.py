"""Modelo de 06b-contador: el bit alto de un contador de W bits tras n ciclos sin reset."""


def alto(n, w):
    return (n % (1 << w)) >> (w - 1)
