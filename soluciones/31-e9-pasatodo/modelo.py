"""Modelo bit a bit del pasa todo de Schroeder (solución del ejercicio 26.9)."""


def rnd(p, W=16):
    return (p + (1 << (W - 2))) >> (W - 1)


def sat(v, W=16):
    return max(-(1 << (W - 1)), min((1 << (W - 1)) - 1, v))


class Pasatodo:
    def __init__(self, W=16, AW=12):
        self.W, self.AW = W, AW
        self.mem = [0] * (1 << AW)
        self.wp = 0

    def muestra(self, x, d, g):
        q = self.mem[(self.wp - d) % (1 << self.AW)]
        v = sat(x + rnd(q * g, self.W), self.W)
        self.mem[self.wp] = v
        self.wp = (self.wp + 1) % (1 << self.AW)
        return sat(q - rnd(v * g, self.W), self.W)
