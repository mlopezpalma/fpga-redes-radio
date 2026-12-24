"""Solución del ejercicio 28.10: divisor secuencial con restauración para el centroide (Sx/N).

Un bit del cociente por ciclo, del más alto al más bajo: WX ciclos. Con N = 0 el cociente sale todo a unos.
"""
LATENCIA_EXTRA = 1   # ciclo de carga


def divide(sx, n, wx):
    return (1 << wx) - 1 if n == 0 else sx // n
