"""Modelo del ejercicio 19.9: 19a con ACC saturado a 32 bits con signo.

Cada escritura de B suma a ACC el producto escalar de los cuatro int8 de A y
de B; ACC da la vuelta en 32 bits. RES = min(max(ACC >>> DESPL, 0), 127): la
ReLU con recuantización a int8 de una neurona.
"""
ID = 0x19A0_0100
MASCARA = 0xFFFF_FFFF


def int8(x):
    """Byte de 0 a 255 leído en complemento a dos."""
    return x - 256 if x & 0x80 else x


def carriles(palabra):
    """Los cuatro int8 de una palabra de 32 bits, del byte 0 al 3."""
    return [int8((palabra >> (8 * k)) & 0xFF) for k in range(4)]


def con_signo(v, bits=32):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def mezcla(viejo, nuevo, sel):
    """Bytes de `nuevo` donde sel tiene un uno; los de `viejo` en el resto."""
    m = sum(0xFF << (8 * k) for k in range(4) if sel >> k & 1)
    return (viejo & ~m | nuevo & m) & MASCARA


def producto(a, b):
    """A0·B0 + A1·B1 + A2·B2 + A3·B3 con signo."""
    return sum(x * y for x, y in zip(carriles(a), carriles(b)))


def relu8(acc, despl):
    """ReLU y saturación a int8 de ACC desplazado aritméticamente."""
    v = con_signo(acc) >> despl
    return min(max(v, 0), 127)


class Acelerador:
    def __init__(self):
        self.a = self.b = self.acc = self.n = self.despl = 0

    def escribe(self, adr, dato, sel=0xF):
        if adr == 1 and sel & 1 and dato & 1:
            self.acc = self.n = 0
        elif adr == 2:
            self.a = mezcla(self.a, dato, sel)
        elif adr == 3:
            self.b = mezcla(self.b, dato, sel)
            t = con_signo(self.acc) + producto(self.a, self.b)
            self.acc = min(max(t, -2**31), 2**31 - 1) & MASCARA
            self.n = (self.n + 1) & MASCARA
        elif adr == 6 and sel & 1:
            self.despl = dato & 0x1F

    def lee(self, adr):
        return {0: ID, 1: 0, 2: self.a, 3: self.b, 4: self.acc, 5: self.n,
                6: self.despl, 7: relu8(self.acc, self.despl)}[adr]


def empaqueta(v):
    """Lista de int8 (múltiplo de 4) → palabras de 32 bits, byte 0 primero."""
    return [sum((v[i + k] & 0xFF) << (8 * k) for k in range(4))
            for i in range(0, len(v), 4)]


def producto_escalar(x, w):
    """Referencia directa: suma de x[i]·w[i] en 32 bits con signo."""
    return con_signo(sum(a * b for a, b in zip(x, w)))
