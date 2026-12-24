"""Modelo bit a bit de 51a-neurona: MAC cuantizado, requantización con multiplicador
entero y desplazamiento, y ReLU con saturación (igual que rtl/neurona.v y .vhd).

Una neurona con N entradas recibe N pares (x, w), uno por ciclo:
    acc = b + Σ x·w                      x sin signo de BX bits, w con signo de BW bits
    t   = acc·m0 >> (desp - 1)           m0 sin signo de BM bits, 1 ≤ desp ≤ 63
    r   = (t + 1) >> 1                   redondeo: floor(acc·m0/2^desp + 1/2)
    y   = min(max(r, 0), 2^BX - 1)       la ReLU y la saturación son el mismo recorte
Los >> son aritméticos (enteros de Python). Las funciones de cuantificación son las
del capítulo: escala y punto cero, y M = m0·2^-desp.
"""
import math

LATENCIA = 5   # ciclos desde el último par (x, w) hasta y con val_sal


def anchura_acumulador(BX=8, BW=8, NLOG=8):
    """Bits del acumulador sin desbordamiento posible: BX + BW + NLOG + 1 (con sesgo)."""
    return BX + BW + NLOG + 1


def requant(acc, m0, desp, BX=8):
    t = (acc * m0) >> (desp - 1)
    r = (t + 1) >> 1
    return min(max(r, 0), (1 << BX) - 1)


def neurona(xs, ws, b, m0, desp, BX=8):
    """Salida y de una neurona; devuelve también el acumulador."""
    acc = b + sum(int(x) * int(w) for x, w in zip(xs, ws))
    return requant(acc, m0, desp, BX), acc


def multiplicador(M, BM=16):
    """M real > 0 → (m0, desp) con M ≈ m0·2^-desp y 2^(BM-1) ≤ m0 < 2^BM."""
    e = math.floor(math.log2(M))
    m0 = round(M * 2.0 ** (BM - 1 - e))
    if m0 == 1 << BM:          # el redondeo llegó a la potencia siguiente
        m0, e = m0 >> 1, e + 1
    desp = BM - 1 - e
    assert 1 <= desp <= 63, f"M = {M} no cabe con desp de 6 bits"
    return m0, desp


def escala_punto_cero(alfa, beta, bits, con_signo=False):
    """Escala s y punto cero z para el intervalo [alfa, beta] (que contiene el 0)."""
    alfa, beta = min(alfa, 0.0), max(beta, 0.0)
    qmin = -(1 << (bits - 1)) if con_signo else 0
    s = (beta - alfa) / ((1 << bits) - 1)
    z = qmin - round(alfa / s)
    return s, z


def cuantifica(v, s, z, bits, con_signo=False):
    qmin = -(1 << (bits - 1)) if con_signo else 0
    qmax = qmin + (1 << bits) - 1
    return min(max(round(v / s) + z, qmin), qmax)


class Neurona:
    """El circuito ciclo a ciclo: muestra(val, primero, ultimo, x, w, sesgo) → (val_sal, y).
    Sirve para comprobar la latencia y el funcionamiento sin huecos."""
    def __init__(self, m0, desp, BX=8):
        self.m0, self.desp, self.BX = m0, desp, BX
        self.s1 = (0, 0, 0, 0, 0)      # v, pr, ul, p, b
        self.acc, self.fin2 = 0, 0
        self.v3, self.prod = 0, 0
        self.v4, self.t = 0, 0
        self.val_sal, self.y = 0, 0

    def ciclo(self, val, primero, ultimo, x, w, sesgo):
        v1, pr1, ul1, p1, b1 = self.s1
        # etapa 5: redondeo y recorte
        val_sal = self.v4
        y = min(max((self.t + 1) >> 1, 0), (1 << self.BX) - 1) if self.v4 else self.y
        # etapa 4: desplazamiento
        v4, t = self.v3, (self.prod >> (self.desp - 1)) if self.v3 else self.t
        # etapa 3: producto por m0
        v3, prod = self.fin2, (self.acc * self.m0) if self.fin2 else self.prod
        # etapa 2: acumulador
        acc = ((b1 if pr1 else self.acc) + p1) if v1 else self.acc
        fin2 = v1 & ul1
        # etapa 1: producto x·w
        self.s1 = (val, primero, ultimo, x * w, sesgo if (val and primero) else b1)
        self.acc, self.fin2, self.v3, self.prod = acc, fin2, v3, prod
        self.v4, self.t, self.val_sal, self.y = v4, t, val_sal, y
        return val_sal, y
