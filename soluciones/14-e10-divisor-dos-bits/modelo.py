"""Modelo de la solución 14-e10 (divisor que resuelve dos bits por ciclo),
ciclo a ciclo y bit a bit igual que rtl/divisor_dos_bits.v.

Cada ciclo: espera() da waitrequest con las entradas de ese ciclo (combinacional)
y flanco() aplica el flanco de subida. readdata es el registro de lectura, que
cambia en el flanco que acepta la lectura. Enteros de Python, sin coma flotante.
"""
ID = 0x14A0_0100
MASCARA = 0xFFFF_FFFF


def mascara_bytes(be):
    """0xFF en cada byte cuyo bit de byteenable vale 1."""
    return sum(0xFF << (8 * i) for i in range(4) if be >> i & 1)


def divide(a, d, W=32):
    """División con restauración, un bit por iteración.
    Devuelve (cociente, resto, trayectoria de r). Con d = 0 da cociente 2^W − 1
    y resto a, igual que el hardware."""
    q, r, tray = a, 0, [0]
    for _ in range(W):
        rr = (r << 1) | (q >> (W - 1) & 1)
        cabe = rr >= d
        r = (rr - d if cabe else rr) & ((1 << W) - 1)
        q = ((q << 1) | cabe) & ((1 << W) - 1)
        tray.append(r)
    return q, r, tray


class Divisor:
    def __init__(self, W=32):
        self.W = W
        self.mw = (1 << W) - 1
        self.reset()

    def reset(self):
        self.dividendo = self.divisor = self.q = self.r = 0
        self.cuenta = 0
        self.ocupado = self.por_cero = False
        self.readdata = 0

    def espera(self, adr, rd, wr):
        return int(self.ocupado and adr in (2, 3, 4, 5) and (rd or wr))

    def flanco(self, adr=0, rd=0, wr=0, dato=0, be=0xF, rst=0):
        if rst:
            self.reset()
            return
        w = self.W
        esp = self.espera(adr, rd, wr)
        acepta_w, acepta_r = wr and not esp, rd and not esp
        m = mascara_bytes(be) & self.mw
        # lectura registrada: ve el estado anterior al flanco
        if acepta_r:
            estado = (int(self.por_cero) << 1) | int(self.ocupado)
            self.readdata = {0: ID, 1: estado, 2: self.dividendo, 3: self.divisor,
                             4: self.q, 5: self.r}.get(adr, 0)
        if self.ocupado:
            rr = (self.r << 1) | (self.q >> (w - 1) & 1)
            cabe = rr >= self.divisor
            self.r = (rr - self.divisor if cabe else rr) & self.mw
            self.q = ((self.q << 1) | cabe) & self.mw
            rr = (self.r << 1) | (self.q >> (w - 1) & 1)
            cabe = rr >= self.divisor
            self.r = (rr - self.divisor if cabe else rr) & self.mw
            self.q = ((self.q << 1) | cabe) & self.mw
            self.cuenta -= 1
            self.ocupado = self.cuenta != 0
        elif acepta_w:
            if adr == 2:
                self.dividendo = (self.dividendo & ~m | dato & m) & self.mw
            if adr == 3:
                self.divisor = (self.divisor & ~m | dato & m) & self.mw
                self.q, self.r = self.dividendo, 0
                self.cuenta, self.ocupado = w // 2, True
                self.por_cero = self.divisor == 0
        return esp


def ciclos_espera(k, W=32):
    """Ciclos de waitrequest de una lectura de COCIENTE pedida k ciclos después
    del flanco que acepta la escritura de DIVISOR (k ≥ 1): la división ocupa los
    W flancos siguientes."""
    return max(0, W // 2 + 1 - k)
