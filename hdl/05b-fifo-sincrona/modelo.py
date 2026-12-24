"""Modelo ciclo a ciclo de la FIFO síncrona (rtl/fifo_sincrona.v), y utilidades de colas para el capítulo 5."""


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


def simula(entradas, AW=4):
    """entradas: lista de (esc, din, lee) por ciclo. Devuelve, tras cada flanco,
    (dout si valido, valido, llena, vacia, ocupacion)."""
    f, sal = FifoSincrona(AW), []
    for esc, din, lee in entradas:
        f.flanco(esc, din, lee)
        sal.append((f.dout if f.valido else None, f.valido, f.llena(), f.vacia(), f.ocupacion()))
    return sal


def ocupaciones_aleatorias(p, q, ciclos, AW=10, semilla=5):
    """Ocupación en cada ciclo con escritura de probabilidad p y lectura de probabilidad q (Bernoulli)."""
    import numpy as np
    rng = np.random.default_rng(semilla)
    es, ls = rng.random(ciclos) < p, rng.random(ciclos) < q
    f, oc = FifoSincrona(AW), np.empty(ciclos, dtype=np.int64)
    for k in range(ciclos):
        f.flanco(bool(es[k]), k, bool(ls[k]))
        oc[k] = f.ocupacion()
    return oc
