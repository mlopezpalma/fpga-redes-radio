"""Modelo de referencia del control automático de ganancia de 47c (bit a bit igual que rtl/agc.v).

y = sat(x·g / 2^GF); el acumulador de la ganancia suma R − |y| en cada muestra y g son sus GW bits altos:
g[n+1] = g[n] + μ·(R − |y[n]|) con μ = 2^-(GF+S) en unidades de ganancia.
"""
import numpy as np

W = 12        # bits de la entrada y de la salida
GW = 16       # bits de la ganancia g (sin signo)
GF = 8        # bits de fracción de g: g = 256 es ganancia 1
S = 6         # bits de fracción extra del acumulador: μ = 2^-(GF+S)
REF = 512     # objetivo de la media de |y|
G0 = 1 << GF  # ganancia tras el reset: 1
LIM = (1 << (W - 1)) - 1


class Agc:
    def __init__(self, s=S, ref=REF):
        self.s, self.ref = s, ref
        self.acc = G0 << s
        self.p = 0
        self.y = 0

    def paso(self, x):
        g = self.acc >> self.s
        p = x * g
        y = max(-LIM, min(LIM, self.p >> GF))
        acc = self.acc + self.ref - abs(self.y)
        acc = max(0, min((1 << (GW + self.s)) - 1, acc))
        self.p, self.y, self.acc = p, y, acc
        return y, acc >> self.s


def senal(n, niveles, f=0.0123, semilla=3):
    """Tono de frecuencia f (ciclos/muestra) cuya amplitud salta por los «niveles» en tramos iguales."""
    rng = np.random.default_rng(semilla)
    amp = np.repeat(niveles, -(-n // len(niveles)))[:n]
    x = amp * np.sin(2 * np.pi * f * np.arange(n) + rng.uniform(0, 6.28))
    return [int(v) for v in np.clip(np.round(x), -LIM, LIM)]


def ejecuta(x, **kw):
    a = Agc(**kw)
    r = np.array([a.paso(v) for v in x])
    return r[:, 0], r[:, 1]
