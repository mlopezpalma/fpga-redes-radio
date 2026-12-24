"""Modelo del ejercicio 9: sorted(), con latencia ⌈D / R⌉ ciclos."""
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "hdl" / "10a-ordenacion"))
import redes  # noqa: E402

N, W, RED, CADA = 8, 8, "par_impar", 2
D = len(redes.capas(redes.REDES[RED](N), N))
LATENCIA = -(-D // CADA)                               # 3 ciclos con D = 6
MINIMO, MAXIMO = 0, (1 << W) - 1


def empaqueta(v, w=W):
    return sum((x & ((1 << w) - 1)) << (i * w) for i, x in enumerate(v))


def desempaqueta(bus, n=N, w=W):
    return [(bus >> (i * w)) & ((1 << w) - 1) for i in range(n)]


def ordena(v):
    return sorted(v)
