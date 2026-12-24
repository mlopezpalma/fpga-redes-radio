"""Modelo de referencia del decodificador de cuadratura (bit a bit igual que rtl/cuadratura.v)
y un encoder ideal que da las señales A y B de un ángulo."""
import math


def _c2(v, w):
    v &= (1 << w) - 1
    return v - (1 << w) if v >> (w - 1) else v


class Cuadratura:
    """paso(a, b, muestra, rst) avanza un flanco y devuelve las salidas registradas."""

    def __init__(self, PW=32, VW=16, TW=24):
        self.PW, self.VW, self.TW = PW, VW, TW
        self.sa = self.sb = 0          # 3 bits; el reset los llena con la entrada
        self.reset()

    def reset(self):
        self.pos = self.pos_ant = self.vel = self.val = self.err = 0
        self.per, self.cuenta, self.sentido = (1 << self.TW) - 1, 0, 0

    def salidas(self):
        return dict(pos=self.pos, vel=self.vel, per=self.per, sentido=self.sentido, val=self.val, err=self.err)

    def paso(self, a, b, muestra=0, rst=0):
        sa, sb = self.sa, self.sb
        ca = ((sa >> 2) ^ (sa >> 1)) & 1
        cb = ((sb >> 2) ^ (sb >> 1)) & 1
        atras = ((sa >> 2) ^ (sb >> 1)) & 1
        a1 = (sa >> 1) & 1
        self.sa, self.sb = ((sa << 1) | a) & 7, ((sb << 1) | b) & 7
        if rst:
            self.sa, self.sb = 7 * a, 7 * b
            self.reset()
            return self.salidas()
        tope = (1 << self.TW) - 1
        pos = self.pos
        if ca ^ cb:
            self.pos = _c2(pos - 1 if atras else pos + 1, self.PW)
            self.sentido = atras
        if ca & cb:
            self.err = 1
        self.val = muestra
        if muestra:
            self.vel = _c2(pos - self.pos_ant, self.VW)
            self.pos_ant = pos
        if ca and a1:
            self.per, self.cuenta = self.cuenta, 1
        elif self.cuenta != tope:
            self.cuenta += 1
        else:
            self.per = self.cuenta
        return self.salidas()


def encoder(theta, N):
    """Señales (A, B) de un encoder ideal de N líneas en el ángulo theta (rad); A adelanta a B si gira en positivo."""
    f = (theta / (2 * math.pi) * N) % 1.0
    return int(f < 0.5), int(0.25 <= f < 0.75)
