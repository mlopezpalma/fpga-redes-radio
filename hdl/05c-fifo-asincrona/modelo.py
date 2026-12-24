"""Modelo de la FIFO asíncrona (rtl/fifo_asincrona.v), exacto flanco a flanco.

Los dos dominios se simulan por orden de tiempo: en cada flanco de subida de wclk o de rclk se actualizan solo los
registros de ese dominio, con los registros del otro tal como estaban. Si nunca coinciden dos flancos, el modelo
predice cada salida del RTL bit a bit. También da el caudal y la ocupación de las figuras del capítulo 5.
"""


def gray(b):
    return b ^ (b >> 1)


class FifoAsincrona:
    def __init__(self, AW=4):
        self.AW, self.D, self.M = AW, 1 << AW, 2 << AW
        self.mem = [None] * self.D
        # escritura
        self.be = self.ge = self.gl1 = self.gl2 = 0
        self.llena = 0
        # lectura
        self.bl = self.gl = self.ge1 = self.ge2 = 0
        self.vacia, self.valido, self.dout = 1, 0, None

    def lleno_si(self, g, gl):
        alto = (3 << (self.AW - 1))            # los dos bits altos
        return int(g == gl ^ alto)

    def flanco_w(self, esc, din, rst=0):
        if rst:
            self.be = self.ge = self.gl1 = self.gl2 = self.llena = 0
            return False
        e = bool(esc) and not self.llena
        if e:
            self.mem[self.be % self.D] = din
        be_s = (self.be + e) % self.M
        ge_s = gray(be_s)
        self.llena = self.lleno_si(ge_s, self.gl2)
        self.gl2, self.gl1 = self.gl1, self.gl
        self.be, self.ge = be_s, ge_s
        return e

    def flanco_r(self, lee, rst=0):
        if rst:
            self.bl = self.gl = self.ge1 = self.ge2 = self.valido = 0
            self.vacia = 1
            return False
        l = bool(lee) and not self.vacia
        if l:
            self.dout = self.mem[self.bl % self.D]
        bl_s = (self.bl + l) % self.M
        gl_s = gray(bl_s)
        self.vacia = int(gl_s == self.ge2)
        self.ge2, self.ge1 = self.ge1, self.ge
        self.bl, self.gl = bl_s, gl_s
        self.valido = int(l)
        return l

    def ocupacion(self):
        return (self.be - self.bl) % self.M


def reproduce(eventos, AW=4):
    """eventos: lista de (t, 'w', rst, esc, din) o (t, 'r', rst, lee). Devuelve, en el mismo orden, las salidas del dominio
    tras cada flanco: ('w', llena) o ('r', dout si valido, valido, vacia)."""
    f, sal = FifoAsincrona(AW), []
    for ev in sorted(eventos, key=lambda e: e[0]):
        if ev[1] == "w":
            f.flanco_w(ev[3], ev[4], ev[2])
            sal.append((ev[0], "w", f.llena))
        else:
            f.flanco_r(ev[3], ev[2])
            sal.append((ev[0], "r", f.dout if f.valido else None, f.valido, f.vacia))
    return sal


def flancos(tw, tr, fase_r, t_fin):
    """Tiempos de los flancos de subida de los dos relojes, ordenados: [(t, 'w'|'r'), ...]."""
    ev = [(k * tw, "w") for k in range(int(t_fin // tw) + 1)]
    ev += [(fase_r + k * tr, "r") for k in range(int((t_fin - fase_r) // tr) + 1)]
    return sorted(ev)


def caudal(AW, tw, tr, fase_r=0.37, t_fin=20000.0, rafaga=None, pausa=0):
    """Escritor que escribe siempre que no ve llena (o en ráfagas de 'rafaga' palabras separadas por 'pausa'
    ciclos), y lector que lee siempre que no ve vacía. Devuelve (palabras leídas por ciclo de escritura,
    ocupación máxima, serie de (t, ocupación))."""
    f = FifoAsincrona(AW)
    n_w = leidas = escritas_en_rafaga = espera = 0
    oc_max, serie = 0, []
    for t, d in flancos(tw, tr, fase_r, t_fin):
        if d == "w":
            n_w += 1
            quiere = True
            if rafaga:
                if espera:
                    espera -= 1
                    quiere = False
            if f.flanco_w(quiere, n_w) and rafaga:
                escritas_en_rafaga += 1
                if escritas_en_rafaga == rafaga:
                    escritas_en_rafaga, espera = 0, pausa
        else:
            leidas += f.flanco_r(True)
        oc = f.ocupacion()
        oc_max = max(oc_max, oc)
        serie.append((t, oc))
    return leidas / n_w, oc_max, serie
