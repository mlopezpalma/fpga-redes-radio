"""Modelo de 12-e10-firma-misr: 12a-carga y un MISR m ← paso_lfsr(m) ⊕ x de la última unidad."""


class CargaMISR:
    def __init__(self, k=4, w=16, poly=0xB400, ciclos=300):
        self.k, self.w, self.poly, self.ciclos = k, w, poly, ciclos
        self.mask = (1 << w) - 1
        self.reset()

    def reset(self):
        self.cuenta, self.m = 0, 0
        self.l = [i + 1 for i in range(self.k)]
        self.a = [0] * self.k
        self.x = [0] * self.k

    def lfsr(self, v):
        return (v >> 1) ^ (self.poly if v & 1 else 0)

    def paso(self, rst=0):
        if rst:
            self.reset()
        elif self.ciclos == 0 or self.cuenta != self.ciclos:
            k, l, a, x = self.k, self.l, self.a, self.x
            self.cuenta = (self.cuenta + 1) & 0xFFFFFFFF
            self.m = self.lfsr(self.m) ^ x[-1]
            self.l = [self.lfsr(v) for v in l]
            self.a = [(a[i] + (l[i] ^ l[(i + 1) % k])) & self.mask for i in range(k)]
            self.x = [(x[i - 1] if i else 0) ^ a[i] for i in range(k)]
        return self.salidas()

    def salidas(self):
        return self.m, int(self.ciclos != 0 and self.cuenta == self.ciclos)
