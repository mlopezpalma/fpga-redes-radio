"""Modelo bit a bit de 31c-clasificador: rasgos de una trama de audio y red densa 4-8-4 con enteros.

Rasgos de cada trama de N = 2^LN muestras (x con signo de W bits):
    A = Σ|x[n]|,  D = Σ|x[n] - x[n-1]|,  Z = cambios de signo,  M = max|x[n]|
    f = [L(A), L(D) - L(A), Z >> 1, L(M) + 8·LN - L(A)]
con L(v) = 8·k + (3 bits bajo el 1 de mayor peso de v), el log2 de Mitchell en octavos (k = posición de ese 1).
La red: h_j = min(255, max(0, b1_j + Σ w1_ji f_i) >> S1); logit_k = b2_k + Σ w2_kj h_j; clase = argmax.
Los pesos están en rtl/*.hex y S1 en rtl/red.vh; los escribe entrena.py.
"""
import re
from pathlib import Path

RTL = Path(__file__).resolve().parent / "rtl"
W, LN = 16, 9
N = 1 << LN
CLASES = ["silencio", "tono", "ruido", "golpe"]


def log2m(v):
    """log2 de Mitchell en octavos: 8·k + 3 bits de mantisa (0 para v = 0)."""
    if v <= 0:
        return 0
    k = v.bit_length() - 1
    return 8 * k + (((v << 3) >> k) & 7)


def rasgos(A, D, Z, M):
    la = log2m(A)
    return [la, log2m(D) - la, Z >> 1, log2m(M) + 8 * LN - la]


def rasgos_trama(xs, xp=0):
    """Rasgos de una trama de N muestras; xp es la última muestra de la trama anterior."""
    A = D = Z = M = 0
    for x in xs:
        A += abs(x)
        D += abs(x - xp)
        Z += (x < 0) != (xp < 0)
        M = max(M, abs(x))
        xp = x
    return rasgos(A, D, Z, M)


def _hex(nombre, bits):
    vals = [int(t, 16) for t in (RTL / nombre).read_text().split()]
    return [v - (1 << bits) if v >> (bits - 1) else v for v in vals]


def cargar_pesos():
    s1 = int(re.search(r"S1\s*=\s*(\d+)", (RTL / "red.vh").read_text()).group(1))
    return {"w1": _hex("pesos1.hex", 8), "b1": _hex("sesgos1.hex", 24),
            "w2": _hex("pesos2.hex", 8), "b2": _hex("sesgos2.hex", 24), "S1": s1}


def red(f, P):
    """(clase, logit de la clase, capa oculta) con enteros, en el orden del hardware."""
    h = []
    for j in range(8):
        acc = P["b1"][j] + sum(P["w1"][4 * j + i] * f[i] for i in range(4))
        h.append(0 if acc < 0 else min(255, acc >> P["S1"]))
    mejor, clase = None, 0
    for k in range(4):
        acc = P["b2"][k] + sum(P["w2"][8 * k + j] * h[j] for j in range(8))
        if mejor is None or acc > mejor:
            mejor, clase = acc, k
    return clase, mejor, h


class Clasificador:
    """El circuito muestra a muestra: devuelve (rasgos, clase, logit) al cerrar cada trama, o None."""
    def __init__(self, P=None):
        self.P = P or cargar_pesos()
        self.reset()

    def reset(self):
        self.xp, self.n, self.buf = 0, 0, []

    def muestra(self, x):
        self.buf.append(x)
        if len(self.buf) < N:
            return None
        f = rasgos_trama(self.buf, self.xp)
        self.xp, self.buf = self.buf[-1], []
        clase, mejor, _ = red(f, self.P)
        return f, clase, mejor
