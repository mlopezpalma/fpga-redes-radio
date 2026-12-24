"""Modelo del ejercicio 1.10: divisor módulo M; el LED cambia cada M ciclos."""


def salidas(n, M=5):
    """Valor de led tras cada uno de los n primeros flancos después del reset."""
    return [((k + 1) // M) & 1 for k in range(n)]
