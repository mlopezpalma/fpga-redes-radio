"""Modelo bit a bit de 31a-eco: y[n] = sat(x[n] + round(g·y[n-d] / 2^(W-1))).

Trabaja con enteros. La línea de retardo es una lista de 2^AW muestras que empieza a cero y no se borra con
el reset (igual que la BRAM); el reset solo pone el puntero de escritura a cero.
"""


class Eco:
    def __init__(self, W=16, AW=12):
        self.W, self.AW = W, AW
        self.mem = [0] * (1 << AW)
        self.wp = 0

    def reset(self):
        self.wp = 0

    def muestra(self, x, d, g):
        W = self.W
        q = self.mem[(self.wp - d) % (1 << self.AW)]
        r = (q * g + (1 << (W - 2))) >> (W - 1)          # redondeo al más cercano (empates hacia arriba)
        y = max(-(1 << (W - 1)), min((1 << (W - 1)) - 1, x + r))
        self.mem[self.wp] = y
        self.wp = (self.wp + 1) % (1 << self.AW)
        return y


def eco(xs, d, g, W=16, AW=12):
    """Salida para una secuencia de entrada con d y g fijos, desde una memoria a cero."""
    e = Eco(W, AW)
    return [e.muestra(x, d, g) for x in xs]


def q15(v, W=16):
    """Ganancia real → entero Q1.(W-1), redondeada y saturada."""
    return max(-(1 << (W - 1)), min((1 << (W - 1)) - 1, round(v * (1 << (W - 1)))))
