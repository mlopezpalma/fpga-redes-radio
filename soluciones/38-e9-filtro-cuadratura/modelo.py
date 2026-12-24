"""Modelo del decodificador con filtro (ejercicio 33.9), bit a bit igual que rtl/cuadratura_filtro.v."""


def _c2(v, w):
    v &= (1 << w) - 1
    return v - (1 << w) if v >> (w - 1) else v


class Filtro:
    def __init__(self, K=4, PW=32):
        self.K, self.PW = K, PW
        self.sa = self.sb = 0
        self.fa = self.fb = self.pa = self.pb = self.na = self.nb = 0
        self.pos = self.err = 0

    def paso(self, a, b, rst=0):
        sa1, sb1 = (self.sa >> 1) & 1, (self.sb >> 1) & 1
        fa, fb, pa, pb = self.fa, self.fb, self.pa, self.pb
        ca, cb, atras = fa ^ pa, fb ^ pb, pa ^ fb
        self.sa, self.sb = ((self.sa << 1) | a) & 3, ((self.sb << 1) | b) & 3
        if rst:
            self.sa, self.sb = 3 * a, 3 * b
            self.fa, self.fb, self.pa, self.pb, self.na, self.nb = a, b, a, b, 0, 0
            self.pos = self.err = 0
            return self.pos, self.err
        self.pa, self.pb = fa, fb
        for s, f, n in (("a", sa1, None), ("b", sb1, None)):
            cur, cnt = getattr(self, "f" + s), getattr(self, "n" + s)
            if f == cur:
                cnt = 0
            elif cnt == self.K - 1:
                cur, cnt = f, 0
            else:
                cnt += 1
            setattr(self, "f" + s, cur)
            setattr(self, "n" + s, cnt)
        if ca ^ cb:
            self.pos = _c2(self.pos - 1 if atras else self.pos + 1, self.PW)
        if ca & cb:
            self.err = 1
        return self.pos, self.err
