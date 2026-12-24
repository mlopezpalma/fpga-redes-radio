"""Modelo de referencia de 49a-lvds-iq, ciclo a ciclo igual que rtl/lvds_iq.v y rtl/lvds_iq.vhd.

El bus LVDS de recepción del AD9361 (UG-570, rev. A) lleva 6 bits por flanco de DATA_CLK (DDR). Cada muestra
de 12 bits viaja en dos palabras, primero los 6 bits altos; el orden es IMSB, QMSB, ILSB, QLSB en 1R1T y
I1 MSB, Q1 MSB, I1 LSB, Q1 LSB, I2 MSB, Q2 MSB, I2 LSB, Q2 LSB en 2R2T. RX_FRAME (modo del 50 %) está alto
en las palabras altas del canal 1 (1R1T) o en las cuatro del canal 1 (2R2T) y bajo en las demás.

Tras los IDDR, cada ciclo de clk = DATA_CLK trae dos palabras: d_r (flanco de subida) y d_f (el de bajada
siguiente), y sus bits de trama fr_r y fr_f. La trama puede empezar en cualquiera de los dos flancos: el
diseño forma los pares {d_r, d_f} (fase 0) o {d_f anterior, d_r} (fase 1) y elige la fase en la que la
trama sube entre dos pares.

Uso: python modelo.py  → imprime un ejemplo de entramado.
"""
import random

LATENCIA = 3     # ciclos desde que entra el último par de una trama hasta val


def s12(v):
    v &= 0xFFF
    return v - 0x1000 if v & 0x800 else v


def palabras(muestras, dos):
    """Palabras de 6 bits y bits de trama, en orden de flancos, para una lista de muestras.
    muestras: [(i0, q0, i1, q1)] enteros de 12 bits con signo (i1 y q1 se ignoran si dos = 0)."""
    w, f = [], []
    for i0, q0, i1, q1 in muestras:
        canales = [(i0, q0), (i1, q1)] if dos else [(i0, q0)]
        for c, (i, q) in enumerate(canales):
            alto = 1 if c == 0 else 0
            w += [(i >> 6) & 63, (q >> 6) & 63, i & 63, q & 63]
            f += [alto] * 4 if dos else [1, 1, 0, 0]
    return w, f


def bus(muestras, dos, desfase=0, relleno=0):
    """Entradas ciclo a ciclo (d_r, d_f, fr_r, fr_f): desfase = flancos de relleno delante (0 o impar
    desplaza la trama medio ciclo); relleno = palabras de relleno con trama baja."""
    w, f = palabras(muestras, dos)
    w = [0] * (desfase + relleno) + w
    f = [0] * (desfase + relleno) + f
    if len(w) % 2:
        w.append(0)
        f.append(0)
    return [(w[k], w[k + 1], f[k], f[k + 1]) for k in range(0, len(w), 2)]


class LvdsIQ:
    """El diseño registro a registro. paso(entrada, modo2r) devuelve las salidas tras el flanco."""

    def __init__(self):
        self.reinicia()

    def reinicia(self):
        # etapa 1: entradas registradas y la palabra de bajada anterior
        self.r = (0, 0, 0, 0)
        self.p_f, self.p_frf = 0, 0
        # etapa 2: par alineado
        self.fase = 0
        self.a, self.b, self.fa, self.fb, self.pv = 0, 0, 0, 0, 0
        self.fb_ant = 0
        # etapa 3: deentramado
        self.pos, self.eng, self.buena = 0, 0, 0
        self.im, self.qm = 0, 0
        self.ti0, self.tq0 = 0, 0
        self.i0 = self.q0 = self.i1 = self.q1 = 0
        self.val, self.err = 0, 0

    def salidas(self):
        return (self.i0, self.q0, self.i1, self.q1, self.val, self.err, self.eng)

    def paso(self, ent, modo2r, rst=0):
        if rst:   # el reset no toca la etapa 1 ni los datos del par (a, b)
            r, a, b = self.r, self.a, self.b
            self.reinicia()
            self.p_f, self.p_frf = r[1], r[3]
            self.r, self.a, self.b = ent, a, b
            return self.salidas()
        d_r, d_f, fr_r, fr_f = ent
        r_r, r_f, r_frr, r_frf = self.r
        # ---- etapa 3 (lee el par de la etapa 2)
        ult = 3 if modo2r else 1
        n_pos, n_eng, n_buena = self.pos, self.eng, self.buena
        n_im, n_qm, n_ti0, n_tq0 = self.im, self.qm, self.ti0, self.tq0
        n_i0, n_q0, n_i1, n_q1 = self.i0, self.q0, self.i1, self.q1
        n_val, n_err = 0, 0
        if self.pv:
            inicio = self.fa and not self.fb_ant
            p = 0 if inicio else self.pos
            esperado = 1 if (p == 0 or (modo2r and p == 1)) else 0
            ok = int(self.fa == esperado and self.fb == esperado)
            if inicio:   # una trama nueva; si llega fuera de su sitio, es un error
                n_eng, n_buena, n_err = 1, ok, int(self.eng and self.pos != 0)
            elif self.eng:
                n_eng, n_buena, n_err = ok, self.buena & ok, 1 - ok
            if p % 2 == 0:
                n_im, n_qm = self.a, self.b
            else:
                i, q = s12(self.im << 6 | self.a), s12(self.qm << 6 | self.b)
                if p == 1 and modo2r:
                    n_ti0, n_tq0 = i, q
                elif p == ult:
                    if modo2r:
                        n_i0, n_q0, n_i1, n_q1 = self.ti0, self.tq0, i, q
                    else:
                        n_i0, n_q0 = i, q
                    n_val = n_eng & n_buena
            n_pos = 0 if p == ult else p + 1
        # ---- etapa 2 (lee la etapa 1): par alineado según la fase
        n_fase = self.fase
        if self.fase == 0:
            pa, pb, pfa, pfb = r_r, r_f, r_frr, r_frf
        else:
            pa, pb, pfa, pfb = self.p_f, r_r, self.p_frf, r_frr
        n_fb_ant = self.fb if self.pv else self.fb_ant
        # trama que sube dentro del par: la fase está mal, se cambia
        if pfb and not pfa:
            n_fase = 1 - self.fase
        n_pv = 1
        # ---- registro
        self.pos, self.eng, self.buena = n_pos, n_eng, n_buena
        self.im, self.qm, self.ti0, self.tq0 = n_im, n_qm, n_ti0, n_tq0
        self.i0, self.q0, self.i1, self.q1 = n_i0, n_q0, n_i1, n_q1
        self.val, self.err = n_val, n_err
        self.fb_ant = n_fb_ant
        self.a, self.b, self.fa, self.fb, self.pv = pa, pb, pfa, pfb, n_pv
        self.fase = n_fase
        self.p_f, self.p_frf = r_f, r_frf
        self.r = (d_r, d_f, fr_r, fr_f)
        return self.salidas()


def simula(entradas, modo2r):
    m = LvdsIQ()
    return [m.paso(e, modo2r) for e in entradas]


def muestras_al_azar(n, semilla=44):
    rng = random.Random(semilla)
    return [tuple(rng.randrange(-2048, 2048) for _ in range(4)) for _ in range(n)]


if __name__ == "__main__":
    ms = muestras_al_azar(3)
    for e in bus(ms, 0, desfase=1):
        print(e)
    sal = [s for s in simula(bus(ms * 4, 0, desfase=1) + [(0, 0, 0, 0)] * 5, 0) if s[4]]
    print(ms, sal)
