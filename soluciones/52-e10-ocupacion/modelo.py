"""Modelo del ejercicio 47.10: el array sistólico de 52a con dos flujos seguidos y su ocupación.

C es bit a bit la de rtl/sistolico.v y rtl/sistolico.vhd: enteros de W bits con
signo, sumados sin saturar en ACC bits. El PE (i, j) hace su MAC k en el ciclo
i + j + k del array ideal; el hardware añade R registros de segmentación.
"""
import numpy as np

R = 2   # registros fuera del array ideal: el de entrada del PE y el del producto


def producto(A, B):
    """C = A·B con enteros de 64 bits: exacto, sin redondeo ni saturación."""
    return np.asarray(A, dtype=np.int64) @ np.asarray(B, dtype=np.int64)


def bits_acumulador(W, K):
    """Bits con signo para sumar K productos de W × W bits con signo."""
    return 2 * W + int(np.ceil(np.log2(K)))


def latencia(N, K):
    """Ciclos desde k = 0 hasta sal_val: K + 2(N − 1) + R."""
    return K + 2 * (N - 1) + R


def ciclos_flujo(N, Ks):
    """Ciclos de productos seguidos, de la primera entrada a la última salida."""
    return sum(Ks) + 2 * (N - 1) + R


def ocupacion(N, Ks):
    """Fracción de ciclos útiles de cada PE: ΣK / (ΣK + 2N − 2 + R)."""
    return sum(Ks) / ciclos_flujo(N, Ks)


def ciclo_mac(i, j, k):
    """Ciclo ideal en que el PE (i, j) multiplica A[i][k] por B[k][j]."""
    return i + j + k


def empaqueta(M, W):
    """Enteros con signo → un entero de len(M)·W bits, elemento 0 abajo."""
    v = 0
    for n, x in enumerate(M):
        v |= (int(x) & ((1 << W) - 1)) << (W * n)
    return v


def desempaqueta(v, n, ancho):
    """Entero de n·ancho bits → lista de n enteros con signo."""
    r = []
    for t in range(n):
        x = (v >> (ancho * t)) & ((1 << ancho) - 1)
        r.append(x - (1 << ancho) if x >> (ancho - 1) else x)
    return r
