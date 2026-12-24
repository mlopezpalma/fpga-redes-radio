"""Modelo de la FIFO con casi_llena (rtl/fifo_casi_llena.v): el de 05b más una salida."""


class FifoSincrona:
    def __init__(self, AW=4):
        self.AW, self.D = AW, 1 << AW
        self.mem = [None] * self.D
        self.pe = self.pl = 0
        self.dout, self.valido = None, 0

    # salidas combinacionales de los registros actuales
    def ocupacion(self):
        return (self.pe - self.pl) % (2 * self.D)

    def vacia(self):
        return int(self.pe == self.pl)

    def llena(self):
        return int(self.pe == self.pl ^ self.D)

    def flanco(self, esc, din, lee):
        """Un flanco de reloj con las entradas de ese ciclo; devuelve si escribió y si leyó."""
        e = esc and not self.llena()
        l = lee and not self.vacia()
        if l:
            self.dout = self.mem[self.pl % self.D]
        if e:
            self.mem[self.pe % self.D] = din
        self.pe = (self.pe + e) % (2 * self.D)
        self.pl = (self.pl + l) % (2 * self.D)
        self.valido = int(l)
        return e, l


def simula(entradas, AW=4, UMBRAL=12):
    """entradas: lista de (esc, din, lee) por ciclo. Devuelve, tras cada flanco,
    (dout si valido, valido, llena, vacia, ocupacion)."""
    f, sal = FifoSincrona(AW), []
    for esc, din, lee in entradas:
        f.flanco(esc, din, lee)
        sal.append((f.dout if f.valido else None, f.valido, f.llena(), f.vacia(), f.ocupacion(),
                    int(f.ocupacion() >= UMBRAL)))
    return sal

