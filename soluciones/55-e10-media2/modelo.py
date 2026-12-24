"""Modelo de la media 2×2 con paso 2 (ejercicio 10 del capítulo 55), en enteros:
y = (a + b + c + d + 2) >> 2 en cada canal; la última fila o columna impar se descarta."""
import numpy as np


def media2(a):
    """a: (H, W, C) enteros 0..255 → (H//2, W//2, C)."""
    a = np.asarray(a, dtype=np.int64)
    h, w = a.shape[0] // 2, a.shape[1] // 2
    b = a[:2 * h, :2 * w].reshape(h, 2, w, 2, a.shape[2])
    return (b.sum(axis=(1, 3)) + 2) >> 2
