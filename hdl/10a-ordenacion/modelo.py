"""Modelo de referencia de la red de ordenación (10a, 10b, 10c y 10d).

La especificación es sorted(): la red da los N números de menor a mayor,
D ciclos después, con D el número de capas de la red.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import redes  # noqa: E402

N, W, RED = 8, 8, "par_impar"
LATENCIA = len(redes.capas(redes.REDES[RED](N), N))   # 6 capas, 6 ciclos
MINIMO, MAXIMO = 0, (1 << W) - 1                       # sin signo


def empaqueta(v, w=W):
    """Lista de N enteros → bus plano, el elemento 0 en los bits bajos."""
    return sum((x & ((1 << w) - 1)) << (i * w) for i, x in enumerate(v))


def desempaqueta(bus, n=N, w=W):
    return [(bus >> (i * w)) & ((1 << w) - 1) for i in range(n)]


def ordena(v):
    return sorted(v)
