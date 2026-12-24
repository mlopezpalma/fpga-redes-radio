"""Modelo de referencia del lazo de Costas de 47a (bit a bit igual que rtl/costas.v y rtl/costas.vhd).

Lazo de 2.º orden: mezclador complejo con el NCO de hdl/43a-nco, detector de fase (BPSK o QPSK),
filtro PI con ganancias 2^GP y 2^GI (desplazamientos) y el acumulador del NCO como integrador.
El modelo simula registro a registro: cada llamada a paso() es un flanco de reloj.
"""
import importlib.util
from pathlib import Path

import numpy as np

_spec = importlib.util.spec_from_file_location(
    "modelo_43a", Path(__file__).resolve().parents[1] / "43a-nco" / "modelo.py")
_nco = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_nco)

N, P, A = 32, 12, 16      # NCO de 43a
W = 12                    # bits de la entrada I y Q
GP, GI = 14, 8            # ganancias proporcional e integral: e·2^GP y e·2^GI
RETARDO = 8               # ciclos de e a e: filtro, NCO (4), mezclador (2) y detector


def _c(v, bits):
    """Complemento a dos en «bits» bits."""
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


class Costas:
    def __init__(self, gp=GP, gi=GI, tabla=None):
        self.gp, self.gi = gp, gi
        self.t = [int(v) for v in (_nco.tabla_cuarto(P, A) if tabla is None else tabla)]
        self.M = P - 2
        self.reinicia()

    # ---------------------------------------------------------------- NCO de 43a, etapa a etapa
    def _dir(self, p):
        m = self.M
        d = (~p & ((1 << m) - 1)) if (p >> m) & 1 else p & ((1 << m) - 1)
        return d, (p >> (P - 1)) & 1

    def reinicia(self):
        """Estado tras un reset largo: fase 0 recorrida por toda la cadena; el resto a cero."""
        self.fase = 0
        ps = 0
        pc = (ps + (1 << self.M)) % (1 << P)
        self.dir_s, self.neg_s = self._dir(ps)
        self.dir_c, self.neg_c = self._dir(pc)
        self.ms, self.ns = self.t[self.dir_s], self.neg_s
        self.mc, self.nc = self.t[self.dir_c], self.neg_c
        self.seno = -self.ms if self.ns else self.ms
        self.coseno = -self.mc if self.nc else self.mc
        self.pii = self.pqs = self.pqc = self.pis = 0
        self.yi = self.yq = 0
        self.e = 0
        self.integ = 0
        self.fcw = 0

    def paso(self, xi, xq, fcw0=0, qpsk=0):
        """Un flanco: devuelve (sal_i, sal_q, err, frec) tal como quedan en los registros."""
        # NCO: acumulador, dirección, tabla y signo (los valores de la derecha son los de antes del flanco)
        ps = self.fase >> (N - P)
        pc = (ps + (1 << self.M)) % (1 << P)
        ds, gs = self._dir(ps)
        dc, gc = self._dir(pc)
        seno = -self.ms if self.ns else self.ms
        coseno = -self.mc if self.nc else self.mc
        ms, ns, mc, nc = self.t[self.dir_s], self.neg_s, self.t[self.dir_c], self.neg_c
        fase = (self.fase + self.fcw) % (1 << N)
        # mezclador: y = x · e^{-jθ̂}, dos etapas (productos y sumas con desplazamiento)
        pii, pqs = xi * self.coseno, xq * self.seno
        pqc, pis = xq * self.coseno, xi * self.seno
        yi = (self.pii + self.pqs) >> (A - 1)
        yq = (self.pqc - self.pis) >> (A - 1)
        # detector de fase
        si = -1 if self.yi < 0 else 1
        sq = -1 if self.yq < 0 else 1
        e = si * self.yq - (sq * self.yi if qpsk else 0)
        # filtro PI y palabra de sintonía
        integ = _c(self.integ + (self.e << self.gi), N)
        fcw = (fcw0 + (self.e << self.gp) + self.integ) % (1 << N)
        # flanco
        self.fase, self.dir_s, self.neg_s, self.dir_c, self.neg_c = fase, ds, gs, dc, gc
        self.ms, self.ns, self.mc, self.nc = ms, ns, mc, nc
        self.seno, self.coseno = seno, coseno
        self.pii, self.pqs, self.pqc, self.pis = pii, pqs, pqc, pis
        self.yi, self.yq, self.e = yi, yq, e
        self.integ, self.fcw = integ, fcw
        return yi, yq, e, integ


def senal(n, df, fase0=0.0, amp=1024, ruido=0.0, qpsk=0, semilla=42):
    """Símbolos BPSK o QPSK, uno por ciclo, girando df ciclos/muestra, con ruido gaussiano de desviación
    «ruido» LSB por componente. Devuelve (xi, xq, simbolos) en enteros de W bits."""
    rng = np.random.default_rng(semilla)
    if qpsk:
        s = (rng.choice([-1, 1], n) + 1j * rng.choice([-1, 1], n)) / np.sqrt(2)
    else:
        s = rng.choice([-1, 1], n).astype(complex)
    x = amp * s * np.exp(1j * (2 * np.pi * df * np.arange(n) + fase0))
    x = x + ruido * (rng.standard_normal(n) + 1j * rng.standard_normal(n))
    lim = (1 << (W - 1)) - 1
    xi = np.clip(np.round(x.real), -lim, lim).astype(int)
    xq = np.clip(np.round(x.imag), -lim, lim).astype(int)
    return [int(v) for v in xi], [int(v) for v in xq], s


def ejecuta(xi, xq, fcw0=0, qpsk=0, gp=GP, gi=GI):
    """Pasa una secuencia por el modelo; devuelve arrays (sal_i, sal_q, err, frec)."""
    c = Costas(gp, gi)
    r = np.array([c.paso(a, b, fcw0, qpsk) for a, b in zip(xi, xq)])
    return r[:, 0], r[:, 1], r[:, 2], r[:, 3]
