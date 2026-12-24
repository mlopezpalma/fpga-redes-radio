"""Modelo del PID con integrador de Tustin (ejercicio 33.10), bit a bit igual que rtl/pid_tustin.v.

Trabaja con enteros: una llamada a paso() es una muestra (un pulso de en), y devuelve (u, sat).
"""

DEFECTO = dict(W=16, C=18, F=12, FD=2, UMAX=1000, WA=48)
LATENCIA = 5          # flancos desde el que toma en hasta el que pone val a 1


def _c2(v, w):
    v &= (1 << w) - 1
    return v - (1 << w) if v >> (w - 1) else v


def ganancia(x, F=DEFECTO["F"], C=DEFECTO["C"]):
    """Cuantifica una ganancia real a Q(C−F).F con redondeo y saturación."""
    q = round(x * (1 << F))
    return max(-(1 << (C - 1)), min((1 << (C - 1)) - 1, q))


class PID:
    def __init__(self, **kw):
        p = {**DEFECTO, **kw}
        self.W, self.C, self.F, self.FD, self.UMAX, self.WA = (p[k] for k in ("W", "C", "F", "FD", "UMAX", "WA"))
        self.reset()

    def reset(self):
        self.med_ant = self.acc = self.dfil = self.e_ant = 0
        self.sat_alto = self.sat_bajo = 0

    def paso(self, ref, med, kp, ki, kd, aw=1):
        W, F, WA = self.W, self.F, self.WA
        WP = W + 2 + self.C
        L = self.UMAX << F
        e = ref - med
        de = self.med_ant - med
        self.med_ant = med
        pt = kp * e
        inc = ki * (e + self.e_ant)
        self.e_ant = e
        para = aw and ((self.sat_alto and e > 0) or (self.sat_bajo and e < 0))
        if not para:
            s = _c2(self.acc + inc, WA)
            if aw:
                s = max(-L, min(L, s))
            self.acc = s
        dprod = kd * de
        self.dfil = _c2(self.dfil + ((dprod - self.dfil) >> self.FD), WP + 1)
        v = pt + self.acc + self.dfil
        vr = (v + (1 << (F - 1))) >> F
        self.sat_alto, self.sat_bajo = int(vr > self.UMAX), int(vr < -self.UMAX)
        u = max(-self.UMAX, min(self.UMAX, vr))
        return u, int(self.sat_alto or self.sat_bajo)
