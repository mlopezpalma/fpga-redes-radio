"""Modelo del ejercicio 10: N = 4 números de 12 bits con signo, bitónica."""
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "hdl" / "10a-ordenacion"))
import redes  # noqa: E402

N, W, RED = 4, 12, "bitonica"
LATENCIA = len(redes.capas(redes.REDES[RED](N), N))   # 3 ciclos
MINIMO, MAXIMO = -(1 << (W - 1)), (1 << (W - 1)) - 1


def empaqueta(v, w=W):
    return sum((x & ((1 << w) - 1)) << (i * w) for i, x in enumerate(v))


def desempaqueta(bus, n=N, w=W):
    """Cada campo se lee en complemento a dos."""
    u = [(bus >> (i * w)) & ((1 << w) - 1) for i in range(n)]
    return [x - (1 << w) if x >> (w - 1) else x for x in u]


def ordena(v):
    return sorted(v)
