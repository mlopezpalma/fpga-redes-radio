"""Modelo bit a bit de 31b-karplus: la cuerda de Karplus-Strong con enteros.

    y[n] = ruido de un LFSR de 16 bits (>> 1)       durante d muestras tras pulsa
    y[n] = (g·(y[n-d] + y[n-d+1]) + 2^16) >> 17     después (g en Q0.16)

La memoria empieza a cero y no se borra con el reset, como la BRAM.
"""


class Karplus:
    def __init__(self, W=16, AW=10):
        self.W, self.AW = W, AW
        self.mem = [0] * (1 << AW)
        self.reset()

    def reset(self):
        self.wp, self.cuenta, self.lfsr, self.ant = 0, 0, 0xACE1, 0

    def muestra(self, d, g, pulsa=False):
        M = (1 << self.AW) - 1
        q = self.mem[(self.wp - d + 1) & M]
        exc = pulsa or self.cuenta != 0
        self.cuenta = (d - 1) if pulsa else (self.cuenta - 1 if self.cuenta else 0)
        ruido = (self.lfsr - (1 << 16) if self.lfsr >> 15 else self.lfsr) >> 1
        if exc:
            self.lfsr = (self.lfsr >> 1) ^ (0xB400 if self.lfsr & 1 else 0)
        p = (q + self.ant) * g
        self.ant = q
        y = ruido if exc else (p + (1 << 16)) >> 17
        self.mem[self.wp] = y
        self.wp = (self.wp + 1) & M
        return y


def nota(d, g, n, W=16, AW=10):
    """n muestras de una nota pulsada en la muestra 0, desde la memoria a cero."""
    k = Karplus(W, AW)
    return [k.muestra(d, g, pulsa=(i == 0)) for i in range(n)]
