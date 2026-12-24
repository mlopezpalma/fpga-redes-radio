"""Modelo de la solución 54.10: ocupación de cada canal en grupos de 2^K máscaras de 60a."""
C, K = 15, 8


def ocupacion(mascaras, c=C, k=K):
    """Lista de grupos completos; cada grupo, la lista de los c contadores (canal 1 primero)."""
    g = 1 << k
    return [[sum((m >> (j - 1)) & 1 for m in mascaras[i:i + g]) for j in range(1, c + 1)]
            for i in range(0, len(mascaras) - g + 1, g)]
