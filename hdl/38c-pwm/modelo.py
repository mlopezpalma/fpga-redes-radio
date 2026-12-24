"""Modelo de referencia del PWM centrado con tiempo muerto (bit a bit igual que rtl/pwm_centrado.v)."""


class PWM:
    """Un objeto por simulación; paso() avanza un flanco de reloj y devuelve (alto, bajo, inicio)."""

    def __init__(self, W=12):
        self.W = W
        self.reset()

    def reset(self):
        self.cnt, self.sube, self.c_act = 0, 1, 0
        self.p_ant, self.desde = 0, 0
        self.alto = self.bajo = self.inicio = 0

    def paso(self, per, ciclo, tm, rst=0):
        if rst:
            self.reset()
            return self.alto, self.bajo, self.inicio
        p = int(self.cnt < self.c_act)
        cnt, sube, c_act = self.cnt, self.sube, self.c_act
        mask = (1 << self.W) - 1
        if sube:
            if cnt == (per - 1) & mask:
                sube, c_act = 0, ciclo
            else:
                cnt = (cnt + 1) & mask
        else:
            if cnt == 0:
                sube = 1
            else:
                cnt -= 1
        igual = int(p == self.p_ant)
        alto = p & igual & int(self.desde >= tm)
        bajo = (1 - p) & igual & int(self.desde >= tm)
        inicio = int(self.sube == 0 and self.cnt == 0)
        self.desde = 1 if p != self.p_ant else min(self.desde + 1, 255)
        self.p_ant = p
        self.cnt, self.sube, self.c_act = cnt, sube, c_act
        self.alto, self.bajo, self.inicio = alto, bajo, inicio
        return alto, bajo, inicio


def onda(per, ciclo, tm, n, W=12):
    """Las n primeras salidas tras el reset con entradas constantes: listas alto, bajo, inicio."""
    m = PWM(W)
    r = [m.paso(per, ciclo, tm) for _ in range(n)]
    return [x[0] for x in r], [x[1] for x in r], [x[2] for x in r]
