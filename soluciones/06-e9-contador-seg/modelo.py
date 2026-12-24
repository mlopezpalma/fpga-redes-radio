"""Modelo del ejercicio 6.9: la secuencia es la de 06b-contador (bit alto de un contador de W bits)."""


def alto(n, w):
    return (n % (1 << w)) >> (w - 1)
