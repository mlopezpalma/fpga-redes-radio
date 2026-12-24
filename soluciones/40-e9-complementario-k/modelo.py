"""Modelo de 40-e9-complementario-k: el filtro de 40a con K elegido en marcha (entrada k, de 1 a 15).

    θ⁻ = θ + (w − b0),  θ = θ⁻ + redondeo((z − θ⁻)·2^-k)
Con k pequeño el filtro sigue al acelerómetro (arranque rápido); con k grande, al giróscopo.
"""
FS = 16


def ajusta(v, bits=48):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


class Complementario:
    def __init__(self):
        self.th = 0

    def paso(self, w, z, b0, k):
        thp = ajusta(self.th + ((w - b0) << FS))
        e = ajusta((z << FS) - thp)
        self.th = ajusta(thp + ((e + (1 << (k - 1))) >> k))
        return ajusta(self.th >> FS, 32)
