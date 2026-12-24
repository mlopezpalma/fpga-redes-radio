"""Modelo del AGC multiplicativo (ejercicio 42.9), bit a bit igual que rtl/agc_log.v.

La ganancia se corrige en proporción a sí misma: g[n+1] = g[n] + μ·g[n]·(REF − |y[n]|), con μ = 2^-SL.
Cerca del equilibrio, ln g sigue un lazo de 1.er orden con constante 1/(μ·REF), la misma a cualquier nivel.
"""
W, GW, GF, SL, REF = 12, 16, 8, 15, 512
MU_NUM = 2.0 ** -SL
LIM = (1 << (W - 1)) - 1
AB = GW + SL
ACC_MIN = 1 << SL            # g ≥ 1: con g = 0 el lazo no saldría nunca


class AgcLog:
    def __init__(self):
        self.acc = (1 << GF) << SL
        self.p = 0
        self.y = 0

    def paso(self, x):
        g = self.acc >> SL
        p = x * g
        y = max(-LIM, min(LIM, self.p >> GF))
        acc = self.acc + g * (REF - abs(self.y))
        acc = max(ACC_MIN, min((1 << AB) - 1, acc))
        self.p, self.y, self.acc = p, y, acc
        return y, acc >> SL


def senal(n, niveles, f=0.0123, semilla=3):
    import numpy as np
    rng = np.random.default_rng(semilla)
    amp = np.repeat(niveles, -(-n // len(niveles)))[:n]
    x = amp * np.sin(2 * np.pi * f * np.arange(n) + rng.uniform(0, 6.28))
    return [int(v) for v in np.clip(np.round(x), -LIM, LIM)]
