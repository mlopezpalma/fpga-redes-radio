"""Modelo de referencia de 47b-gardner (bit a bit igual que rtl/gardner.v).

Recuperación de reloj con dos muestras por símbolo: interpolador de Farrow parabólico (α = ½), detector de
Gardner, filtro PI y contador módulo 1 que decide cuándo hay símbolo y con qué fracción μ se interpola.
paso() es un flanco de reloj.
"""
import numpy as np

W = 12           # bits de la entrada
F = 16           # bits de fracción del contador η y del paso w (1,0 = 2^16)
MU = 12          # bits de μ
GP, GI = 11, 18  # filtro PI: e >>> GP y (Σe) >>> GI
W0 = 1 << (F - 1)    # paso nominal: ½ (dos muestras por símbolo)
IB = 40          # bits del integrador


def _c(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


class Gardner:
    def __init__(self, gp=GP, gi=GI, lineal=False, abierto=False):
        self.gp, self.gi, self.lineal, self.abierto = gp, gi, lineal, abierto
        self.d = [0, 0, 0, 0]          # x[n], x[n-1], x[n-2], x[n-3]
        self.v2 = self.v1 = self.v0 = self.mu1 = 0
        self.t = self.v0b = self.mu2 = 0
        self.y = 0
        self.eta, self.w, self.mu = 0, W0, 0
        self.stb = [0, 0, 0, 0]        # el aviso de símbolo, retrasado hasta el interpolante
        self.ymid = self.ysim = 0
        self.e, self.ev = 0, 0
        self.integ = 0
        self.sal, self.sal_val = 0, 0

    def paso(self, x):
        d0, d1, d2, d3 = self.d
        # Farrow, etapa 1: coeficientes (por 2) de la parábola por x[m-1..m+2] = d3..d0
        if self.lineal:
            v2, v1 = 0, 2 * (d1 - d2)
        else:
            v2 = d0 - d1 - d2 + d3
            v1 = -d0 + 3 * d1 - d2 - d3
        v0, mu1 = d2, self.mu
        # etapa 2 y 3: Horner, y = ((v2·μ + v1)·μ)/2 + v0
        t = ((self.v2 * self.mu1) >> MU) + self.v1
        v0b, mu2 = self.v0, self.mu1
        y = ((self.t * self.mu2) >> (MU + 1)) + self.v0b
        # contador módulo 1: desborda por abajo una vez por símbolo
        und = self.eta < self.w
        eta = (self.eta - self.w) % (1 << F)
        mu = min(self.eta >> (F - 1 - MU), (1 << MU) - 1) if und else self.mu   # μ = η/w ≈ 2η
        stb = [int(und), self.stb[0], self.stb[1], self.stb[2]]
        # detector de Gardner con el interpolante que llega con el aviso
        s3 = self.stb[3]
        e = self.ymid * (self.y - self.ysim) if s3 else self.e
        ysim = self.y if s3 else self.ysim
        ymid = self.y
        sal, sal_val = (self.y, 1) if s3 else (self.sal, 0)
        # filtro PI: actualiza el paso una vez por símbolo
        if self.ev and not self.abierto:
            integ = _c(self.integ + self.e, IB)   # suma exacta: sin sesgo de truncamiento
            w = (W0 + (self.e >> self.gp) + (self.integ >> self.gi)) % (1 << F)
        else:
            integ, w = self.integ, self.w
        # flanco
        self.d = [x, d0, d1, d2]
        self.v2, self.v1, self.v0, self.mu1 = v2, v1, v0, mu1
        self.t, self.v0b, self.mu2, self.y = t, v0b, mu2, y
        self.eta, self.mu, self.stb = eta, mu, stb
        self.sal, self.sal_val = sal, sal_val
        self.e, self.ev, self.ysim, self.ymid = e, s3, ysim, ymid
        self.integ, self.w = integ, w
        return self.sal, self.sal_val, self.e, self.w


# ---------------------------------------------------------------- señal de prueba
def coseno_alzado(t, alfa):
    """Pulso de coseno alzado (TX y RX con raíz de coseno alzado, capítulo de modulaciones), t en símbolos."""
    t = np.asarray(t, dtype=float)
    den = 1 - (2 * alfa * t) ** 2
    seguro = np.abs(den) > 1e-9
    g = np.where(seguro, np.sinc(t) * np.cos(np.pi * alfa * t) / np.where(seguro, den, 1), np.pi / 4 * np.sinc(1 / (2 * alfa)))
    return g


def senal(n, ppm=0.0, tau=0.0, alfa=0.5, amp=800, ruido=0.0, semilla=1, colas=8):
    """BPSK con pulsos de coseno alzado, 2 muestras por símbolo con el reloj del emisor desviado «ppm» y un
    retardo inicial tau (en símbolos). Devuelve (x enteros de W bits, símbolos)."""
    rng = np.random.default_rng(semilla)
    ts = 2 * (1 + ppm * 1e-6)                     # muestras por símbolo del emisor
    k = int(n / ts) + 2 * colas + 2
    a = rng.choice([-1, 1], k)
    tn = np.arange(n) / ts - tau                  # instante de cada muestra, en símbolos
    x = np.zeros(n)
    for j in range(k):
        m = j - colas
        x += a[j] * coseno_alzado(tn - m, alfa) * (np.abs(tn - m) <= colas)
    x = amp * x + ruido * rng.standard_normal(n)
    lim = (1 << (W - 1)) - 1
    return [int(v) for v in np.clip(np.round(x), -lim, lim)], a, colas


def ejecuta(x, **kw):
    g = Gardner(**kw)
    r = np.array([g.paso(v) for v in x])
    return r[:, 0], r[:, 1], r[:, 2], r[:, 3]
