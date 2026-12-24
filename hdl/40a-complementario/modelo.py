"""Modelo bit a bit de 40a-complementario: filtro complementario de primer orden en coma fija.

Unidades como en 40b-kalman: el ángulo en «pasos» (1 LSB del giróscopo durante una muestra),
con FS = 16 bits fraccionarios en un registro de 48 bits.
    θ⁻ = θ + (w − b0)                       integra el giróscopo (sin multiplicar)
    θ  = θ⁻ + redondeo((z − θ⁻)·2^-K)       el acelerómetro corrige con 1 − α = 2^-K
Equivale a θ = α(θ + w − b0) + (1 − α)z con α = 1 − 2^-K: un paso bajo de z y un paso alto de la integral de w.
Con redondear=False el desplazamiento trunca (el caso que estudia la ecuación del sesgo de truncamiento).
"""
FS = 16
K = 8


def ajusta(v, bits=48):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


class Complementario:
    def __init__(self, k=K, fs=FS, redondear=True):
        self.k, self.fs, self.redondear = k, fs, redondear
        self.th = 0

    def paso(self, w, z, b0=0):
        """Una muestra; devuelve θ en pasos (la parte entera, 32 bits)."""
        thp = ajusta(self.th + ((w - b0) << self.fs))
        e = ajusta((z << self.fs) - thp)
        medio = (1 << (self.k - 1)) if self.redondear else 0
        self.th = ajusta(thp + ((e + medio) >> self.k))
        return ajusta(self.th >> self.fs, 32)
