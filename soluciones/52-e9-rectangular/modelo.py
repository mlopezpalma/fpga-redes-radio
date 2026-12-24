"""Modelo del ejercicio 47.9: array sistólico R × C (C = A·B, A de R × K, B de K × C)."""
import numpy as np

REG = 2   # registro de entrada del PE y registro del producto


def producto(A, B):
    return np.asarray(A, dtype=np.int64) @ np.asarray(B, dtype=np.int64)


def latencia(R, C, K):
    """El último PE, (R − 1, C − 1), hace su MAC K − 1 en el ciclo K − 1 + (R − 1) + (C − 1)."""
    return K + (R - 1) + (C - 1) + REG


def ciclos_flujo(R, C, Ks):
    return sum(Ks) + (R - 1) + (C - 1) + REG


def empaqueta(M, W):
    v = 0
    for n, x in enumerate(M):
        v |= (int(x) & ((1 << W) - 1)) << (W * n)
    return v


def desempaqueta(v, n, ancho):
    r = []
    for t in range(n):
        x = (v >> (ancho * t)) & ((1 << ancho) - 1)
        r.append(x - (1 << ancho) if x >> (ancho - 1) else x)
    return r
