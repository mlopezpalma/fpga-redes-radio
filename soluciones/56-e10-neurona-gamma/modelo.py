"""Modelo de 56-e10-neurona-gamma: neurona binaria de n = N·trozos entradas.

pc = Σ XNOR(x, w);  h = pc ≥ T (neg = 0)  o  h = pc ≤ T (neg = 1).
Plegado de la BN con γ < 0 sin negar los pesos: y ≥ 0 ⇔ a ≤ τ ⇔ pc ≤ ⌊(n + τ)/2⌋.
"""
import math

N, BT = 16, 10


def popcount(x):
    return bin(x).count("1")


def neurona(xs, ws, umbral, neg):
    m = (1 << N) - 1
    pc = sum(popcount(~(x ^ w) & m) for x, w in zip(xs, ws))
    return int(pc <= umbral) if neg else int(pc >= umbral), pc


def umbral_bn(n, g, b, mu, sd):
    """(T, neg) de una BN y = g·(a − μ)/σ + b seguida de signo (y ≥ 0 → 1), a = 2·pc − n."""
    tau = mu - b * sd / g
    if g > 0:
        return min(max(math.ceil((n + tau) / 2), 0), n + 1), 0
    t = math.floor((n + tau) / 2)
    return (n + 1, 0) if t < 0 else (min(t, n), 1)       # t < 0: h = 0 siempre
