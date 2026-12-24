"""Modelo de la FIFO asíncrona con ocup_l (rtl/fifo_ocupacion.v), exacto flanco a flanco; base: 05c.

Los dos dominios se simulan por orden de tiempo: en cada flanco de subida de wclk o de rclk se actualizan solo los
registros de ese dominio, con los registros del otro tal como estaban. Si nunca coinciden dos flancos, el modelo
predice cada salida del RTL bit a bit. También da el caudal y la ocupación de las figuras del capítulo 5.
"""


def gray(b):
    return b ^ (b >> 1)


def de_gray(g):
    b = 0
    while g:
        b ^= g
        g >>= 1
    return b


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
        self.ocup_l = 0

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
            self.ocup_l = 0
            return False
        l = bool(lee) and not self.vacia
        if l:
            self.dout = self.mem[self.bl % self.D]
        bl_s = (self.bl + l) % self.M
        gl_s = gray(bl_s)
        self.vacia = int(gl_s == self.ge2)
        self.ocup_l = (de_gray(self.ge2) - bl_s) % self.M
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
            sal.append((ev[0], "r", f.dout if f.valido else None, f.valido, f.vacia, f.ocup_l))
            assert f.ocup_l <= f.ocupacion(), "ocup_l mayor que la ocupación real"
    return sal

