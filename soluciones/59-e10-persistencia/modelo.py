"""Modelo de la alarma con persistencia del ejercicio 53.10 (bit a bit igual que rtl/persistencia.v).

n cuenta las tramas seguidas de la misma clase (hasta K). Cuando n llega a K: con una anomalía, la alarma
sube con su tipo; con la clase normal, baja (el tipo se conserva).
"""
K = 3


def persistencia(clases, k=K):
    prev, n, alarma, tipo, out = 0, 0, 0, 0, []
    for c in clases:
        n = (n if n == k else n + 1) if c == prev else 1
        prev = c
        if n == k:
            alarma = int(c != 0)
            tipo = c if c != 0 else tipo
        out.append((alarma, tipo))
    return out
