"""Modelo de 12-e9-carga-dsp: como 12a-carga, con a ← a + l·l₊₁ en 2W bits y la cadena con la mitad alta de a."""


class CargaDSP:
    def __init__(self, k=4, w=16, poly=0xB400, ciclos=300):
        self.k, self.w, self.poly, self.ciclos = k, w, poly, ciclos
        self.mask, self.mask2 = (1 << w) - 1, (1 << 2 * w) - 1
        self.reset()

    def reset(self):
        self.cuenta = 0
        self.l = [i + 1 for i in range(self.k)]
        self.a = [0] * self.k
        self.x = [0] * self.k

    def paso(self, rst=0):
        if rst:
            self.reset()
        elif self.ciclos == 0 or self.cuenta != self.ciclos:
            k, l, a, x = self.k, self.l, self.a, self.x
            self.cuenta = (self.cuenta + 1) & 0xFFFFFFFF
            self.l = [(v >> 1) ^ (self.poly if v & 1 else 0) for v in l]
            self.a = [(a[i] + l[i] * l[(i + 1) % k]) & self.mask2 for i in range(k)]
            self.x = [(x[i - 1] if i else 0) ^ (a[i] >> self.w) for i in range(k)]
        return self.salidas()

    def salidas(self):
        return self.x[-1], int(self.ciclos != 0 and self.cuenta == self.ciclos)
