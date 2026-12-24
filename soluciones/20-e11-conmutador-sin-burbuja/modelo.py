"""Modelo de la solución 20-e11: 20b con el arbitraje en el ciclo del último dato (sin burbuja).

`salidas()` da lo combinacional del ciclo (TVALID, TDATA, TLAST y TID de cada salida y TREADY de
cada entrada) a partir del estado; `flanco()` aplica el flanco de reloj. El banco lo ejecuta al lado
del RTL y compara cada señal en cada ciclo. `simula()` hace lo mismo con fuentes y destinos al azar,
sin simulador de HDL: es lo que usan calculos/cap20.py y las figuras para barrer parámetros.
"""
import random


def elige(peticiones, turno, fija):
    """Ganador entre las peticiones (lista de bools), o None. Prioridad fija o turno rotatorio."""
    m = len(peticiones)
    orden = range(m) if fija else [(turno + k) % m for k in range(m)]
    return next((c for c in orden if peticiones[c]), None)


class Conmutador:
    def __init__(self, m=4, s=2):
        self.m, self.s = m, s
        self.ocupada = [False] * s
        self.dueno = [0] * s
        self.turno = [0] * (s + 1)

    def salidas(self, valid, dest, data, last, ready_sal):
        """(m_tvalid, m_tdata, m_tlast, m_tid, s_tready) del ciclo."""
        mv = [self.ocupada[k] and bool(valid[self.dueno[k]]) for k in range(self.s)]
        md = [data[self.dueno[k]] for k in range(self.s)]
        ml = [int(last[self.dueno[k]]) for k in range(self.s)]
        sr = [0] * self.m
        for k in range(self.s):
            if self.ocupada[k] and ready_sal[k]:
                sr[self.dueno[k]] = 1
        return [int(x) for x in mv], md, ml, list(self.dueno), sr

    def flanco(self, valid, dest, data, last, ready_sal, compartido, fija):
        mv, _, ml, _, _ = self.salidas(valid, dest, data, last, ready_sal)
        fin = [bool(mv[k] and ready_sal[k] and ml[k]) for k in range(self.s)]
        excl = {self.dueno[k] for k in range(self.s) if fin[k]}
        ocup = [self.ocupada[k] and not fin[k] for k in range(self.s)]
        for k in range(self.s):
            if fin[k]:
                self.ocupada[k] = False
        valid = [bool(v) and i not in excl for i, v in enumerate(valid)]
        if compartido:
            if not any(ocup):
                g = elige([bool(v) for v in valid], self.turno[self.s], fija)
                if g is not None:
                    self.ocupada[dest[g]], self.dueno[dest[g]] = True, g
                    self.turno[self.s] = (g + 1) % self.m
        else:
            for k in range(self.s):
                if not ocup[k]:
                    g = elige([bool(valid[i]) and dest[i] == k for i in range(self.m)],
                              self.turno[k], fija)
                    if g is not None:
                        self.ocupada[k], self.dueno[k] = True, g
                        self.turno[k] = (g + 1) % self.m


def simula(m=4, s=2, ciclos=20000, largo=4, carga=None, destinos=None, compartido=False,
           fija=False, q=1.0, semilla=20):
    """Simulación del modelo con paquetes de `largo` datos.

    carga[i]: probabilidad por ciclo de que el maestro i, si está libre, empiece un paquete
    (1 = siempre tiene uno, saturado). destinos[i]: lista de salidas posibles (uniforme).
    q: probabilidad de TREADY de cada salida. Devuelve datos servidos por maestro, esperas
    (ciclos desde que TVALID sube hasta el primer apretón) por maestro y datos por salida.
    """
    rng = random.Random(semilla)
    carga = carga or [1.0] * m
    destinos = destinos or [list(range(s))] * m
    c = Conmutador(m, s)
    activo, dest, resto, desde, primero = [False] * m, [0] * m, [0] * m, [0] * m, [False] * m
    servidos, esperas, por_salida = [0] * m, [[] for _ in range(m)], [0] * s
    for t in range(ciclos):
        for i in range(m):
            if not activo[i] and rng.random() < carga[i]:
                activo[i], dest[i], resto[i], desde[i], primero[i] = (
                    True, rng.choice(destinos[i]), largo, t, True)
        valid = [int(a) for a in activo]
        last = [int(activo[i] and resto[i] == 1) for i in range(m)]
        ready = [int(rng.random() < q) for _ in range(s)]
        _, _, _, _, sr = c.salidas(valid, dest, [0] * m, last, ready)
        c.flanco(valid, dest, [0] * m, last, ready, compartido, fija)
        for i in range(m):
            if valid[i] and sr[i]:
                if primero[i]:
                    esperas[i].append(t - desde[i])
                    primero[i] = False
                servidos[i] += 1
                por_salida[dest[i]] += 1
                resto[i] -= 1
                if resto[i] == 0:
                    activo[i] = False
    return {"servidos": servidos, "esperas": esperas, "por_salida": por_salida, "ciclos": ciclos}
