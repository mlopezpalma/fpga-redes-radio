"""Modelo de referencia de 12a-carga (ciclo a ciclo, bit a bit igual que rtl/carga.v y rtl/carga.vhd).

Carga(k, w, poly, ciclos, salto).paso(rst) aplica un flanco de reloj: todos los registros se actualizan a la vez con los
valores de antes. firma_final() simula de un tirón, con NumPy, los CICLOS ciclos de una placa (calculos/cap12.py).
"""
import numpy as np


class Carga:
    def __init__(self, k=4, w=16, poly=0xB400, ciclos=300, salto=1):
        self.k, self.w, self.poly, self.ciclos, self.salto = k, w, poly, ciclos, salto
        self.mask = (1 << w) - 1
        self.reset()

    def reset(self):
        self.cuenta = 0
        self.l = [i + 1 for i in range(self.k)]
        self.a = [0] * self.k
        self.x = [0] * self.k

    def en(self):
        return self.ciclos == 0 or self.cuenta != self.ciclos

    def paso(self, rst=0):
        if rst:
            self.reset()
        elif self.en():
            k, l, a, x = self.k, self.l, self.a, self.x
            self.cuenta = (self.cuenta + 1) & 0xFFFFFFFF
            self.l = [(v >> 1) ^ (self.poly if v & 1 else 0) for v in l]
            self.a = [(a[i] + (l[i] ^ l[(i + self.salto) % k])) & self.mask for i in range(k)]
            self.x = [(x[i - 1] if i else 0) ^ a[i] for i in range(k)]
        return self.salidas()

    def salidas(self):
        fin = int(self.ciclos != 0 and self.cuenta == self.ciclos)
        return self.x[-1], fin


def firma_final(k, ciclos, w=16, poly=0xB400):
    """La firma tras `ciclos` ciclos desde el reset, vectorizada sobre las k unidades."""
    mask = (1 << w) - 1
    l = np.arange(1, k + 1, dtype=np.int64)
    a = np.zeros(k, dtype=np.int64)
    x = np.zeros(k, dtype=np.int64)
    for _ in range(ciclos):
        l, a, x = ((l >> 1) ^ (poly * (l & 1)),
                   (a + (l ^ np.roll(l, -1))) & mask,
                   np.concatenate(([0], x[:-1])) ^ a)
    return int(x[-1])


def actividad(k=16, ciclos=4096, w=16, poly=0xB400):
    """Fracción de ciclos en que cambia cada biestable (l, a, x), media sobre las unidades: la α de la potencia."""
    m = Carga(k, w, poly, 0)
    cambios = {"l": np.zeros(w), "a": np.zeros(w), "x": np.zeros(w)}
    for _ in range(ciclos):
        antes = {"l": list(m.l), "a": list(m.a), "x": list(m.x)}
        m.paso()
        for n in cambios:
            for v0, v1 in zip(antes[n], getattr(m, n)):
                d = v0 ^ v1
                cambios[n] += [(d >> b) & 1 for b in range(w)]
    return {n: c / (ciclos * k) for n, c in cambios.items()}
