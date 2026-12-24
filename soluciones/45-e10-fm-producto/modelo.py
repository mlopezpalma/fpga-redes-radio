"""Modelo del ejercicio 40.10: discriminador de FM por producto cruzado.

c[n] = I[n-1]·Q[n] - Q[n-1]·I[n] = |z|²·sen Δφ: la versión discreta de la
derivada de la fase, sin arcotangente ni división (pide amplitud constante).
Bit a bit igual que rtl/fm_producto.v; la salida es c >> (W-1).
"""
W = 16


def latencia():
    return 3


def producto(muestras, w=W):
    i1 = q1 = 0
    sal = []
    for i, q in muestras:
        sal.append((i1 * q - q1 * i) >> (w - 1))
        i1, q1 = i, q
    return sal
