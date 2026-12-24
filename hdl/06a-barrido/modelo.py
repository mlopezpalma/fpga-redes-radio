"""Modelo de referencia de 06a-barrido (ciclo a ciclo, bit a bit igual que rtl/barrido.v y rtl/barrido.vhd).

paso(boton, rst) aplica un flanco de reloj: todos los registros se actualizan a la vez con los valores de antes.
"""


class Barrido:
    def __init__(self, n_led=6, div=4, m=3):
        self.n, self.div, self.m = n_led, div, m
        self.reset()

    def reset(self):
        self.s1 = self.s2 = self.estable = self.previo = 0
        self.cr = 0
        self.pausa = 0
        self.cuenta = 0
        self.tick = 0          # «paso» del HDL
        self.led = 1
        self.dir = 0

    def paso(self, boton, rst=0):
        if rst:
            self.reset()
            return self.salidas()
        v = dict(vars(self))   # valores antes del flanco
        # 1) sincronizador y antirrebote
        self.s1, self.s2 = boton, v["s1"]
        if v["s2"] == v["estable"]:
            self.cr = 0
        elif v["cr"] == (1 << self.m) - 1:
            self.estable, self.cr = v["s2"], 0
        else:
            self.cr = v["cr"] + 1
        self.previo = v["estable"]
        if v["estable"] and not v["previo"]:
            self.pausa = 1 - v["pausa"]
        # 2) divisor
        if v["cuenta"] == self.div - 1:
            self.cuenta, self.tick = 0, 1
        else:
            self.cuenta, self.tick = v["cuenta"] + 1, 0
        # 3) barrido
        if v["tick"] and not v["pausa"]:
            alto = (v["led"] >> (self.n - 1)) & 1
            if not v["dir"] and alto:
                self.dir, self.led = 1, v["led"] >> 1
            elif v["dir"] and v["led"] & 1:
                self.dir, self.led = 0, v["led"] << 1
            elif not v["dir"]:
                self.led = (v["led"] << 1) & ((1 << self.n) - 1)
            else:
                self.led = v["led"] >> 1
        return self.salidas()

    def salidas(self):
        return self.led, self.pausa


def ciclos_rebote(m):
    """Ciclos que el botón debe quedarse quieto para que el antirrebote lo acepte."""
    return 1 << m
