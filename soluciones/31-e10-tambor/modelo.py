"""Modelo bit a bit del tambor de Karplus-Strong (solución del ejercicio 26.10)."""


class Tambor:
    def __init__(self, W=16, AW=10):
        self.W, self.AW = W, AW
        self.mem = [0] * (1 << AW)
        self.wp, self.cuenta, self.lfsr, self.ant = 0, 0, 0xACE1, 0

    def muestra(self, d, g, pulsa=False):
        M = (1 << self.AW) - 1
        q = self.mem[(self.wp - d + 1) & M]
        exc = pulsa or self.cuenta != 0
        self.cuenta = (d - 1) if pulsa else (self.cuenta - 1 if self.cuenta else 0)
        ruido = (self.lfsr - (1 << 16) if self.lfsr >> 15 else self.lfsr) >> 1
        neg = self.lfsr & 1
        self.lfsr = (self.lfsr >> 1) ^ (0xB400 if self.lfsr & 1 else 0)
        p = (q + self.ant) * g
        self.ant = q
        m = (p + (1 << 16)) >> 17
        y = ruido if exc else (-m if neg else m)
        y = ((y + (1 << (self.W - 1))) & ((1 << self.W) - 1)) - (1 << (self.W - 1))   # W bits, como el HDL
        self.mem[self.wp] = y
        self.wp = (self.wp + 1) & M
        return y
