"""Modelo de la solución 14-e9 (contador de 64 bits con lectura atómica), ciclo a
ciclo y bit a bit igual que rtl/contador64_avalon.v."""
ID = 0x14E9_0100
M32, M64 = (1 << 32) - 1, (1 << 64) - 1


class Contador:
    def __init__(self):
        self.reset()

    def reset(self):
        self.cont = self.sombra = self.readdata = 0
        self.en = 0

    def flanco(self, adr=0, rd=0, wr=0, dato=0, rst=0):
        if rst:
            self.reset()
            return
        if rd:
            self.readdata = [ID, self.en, self.cont & M32, self.sombra][adr]
            if adr == 2:
                self.sombra = self.cont >> 32      # la otra mitad, del mismo ciclo
        if wr and adr == 1:
            self.en = dato & 1
            if dato & 2:
                self.cont = 0
        elif wr and adr == 2:
            self.cont = (self.cont & ~M32 | dato) & M64
        elif wr and adr == 3:
            self.cont = (self.cont & M32 | dato << 32) & M64
        elif self.en:
            self.cont = (self.cont + 1) & M64
