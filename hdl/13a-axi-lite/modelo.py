"""Modelo de referencia de 13a-axi-lite (bit a bit igual que rtl/axi_lite_mac.v y .vhd).

Cada transacción se modela entera: escribe() da BRESP y lee() da (RDATA, RRESP).
Enteros de Python; las operaciones de 32 bits se reducen con & MASCARA.
"""
OKAY, SLVERR = 0, 2
ID = 0x13A0_0100
MASCARA = 0xFFFF_FFFF
CICLOS_ESCRITURA = 3   # con un maestro que nunca espera: AW y W, escritura, B
CICLOS_LECTURA = 2     # AR, R


def con_signo16(v):
    v &= 0xFFFF
    return v - (1 << 16) if v & 0x8000 else v


def mascara_bytes(strb):
    """M de la ecuación de WSTRB: 0xFF en cada byte cuyo bit de strb vale 1."""
    return sum(0xFF << (8 * i) for i in range(4) if strb >> i & 1)


class Periferico:
    def __init__(self):
        self.a = self.b = self.acc = self.n = 0

    def prod(self):
        return (con_signo16(self.a) * con_signo16(self.b)) & MASCARA

    def escribe(self, dir_, dato, strb=0xF):
        r = (dir_ >> 2) & 7
        m = mascara_bytes(strb)
        if r == 1 and strb & 1:
            if dato & 2:
                self.acc = self.n = 0
            elif dato & 1:
                self.acc = (self.acc + self.prod()) & MASCARA
                self.n = (self.n + 1) & MASCARA
        elif r == 2:
            self.a = (self.a & ~m | dato & m) & MASCARA
        elif r == 3:
            self.b = (self.b & ~m | dato & m) & MASCARA
        return SLVERR if r == 7 else OKAY

    def lee(self, dir_):
        r = (dir_ >> 2) & 7
        valores = {0: ID, 1: 0, 2: self.a, 3: self.b, 4: self.prod(),
                   5: self.acc, 6: self.n}
        return (valores[r], OKAY) if r in valores else (0, SLVERR)
