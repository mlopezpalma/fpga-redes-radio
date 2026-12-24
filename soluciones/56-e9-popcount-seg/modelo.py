"""Modelo de 56-e9-popcount-seg: c[n] = popcount(x[n − 2]) (latencia de 2 ciclos)."""
N = 64
LATENCIA = 2


def popcount(x):
    return bin(x).count("1")
