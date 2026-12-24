"""Modelo de referencia del modulador QPSK de 46a (bit a bit igual que rtl/mod_qpsk.v y rtl/mod_qpsk.vhd).

Cada símbolo de 2 bits se mapea con Gray a (±1, ±1): el bit 1 da I y el bit 0 da Q, 0 → +1 y 1 → −1.
El símbolo entra en el FIR de 26a (hdl/26a-fir) seguido de L − 1 ceros: interpolación por L con un
filtro de raíz de coseno alzado (RRC) de N tomas, factor de caída BETA y L muestras por símbolo.
Salida: i[n] = sat_16((sum_k c[k]·x[n−k] + 2^(FRAC−1)) >> FRAC), la fórmula del modelo de 26a.
Uso: python modelo.py  → escribe rtl/rrc_tx.hex.
"""
from pathlib import Path

import numpy as np

L = 4            # muestras por símbolo
BETA = 0.35      # factor de caída del RRC
N = 25           # tomas del RRC (6 símbolos de largo)
WX = 2           # bits de la entrada del FIR: −1, 0 o +1
WC = 18          # bits de los coeficientes
FRAC = 4         # bits fraccionarios de los coeficientes
WO = 16          # bits de la salida
PICO = 8191      # peor caso de la salida (un cuarto de escala: margen para el ruido del canal)
LATENCIA = 5     # flancos desde que se lee d (pide alto) hasta su primera muestra en i, q
HEX = Path(__file__).parent / "rtl" / "rrc_tx.hex"


def rrc(t, beta=BETA):
    """Respuesta al impulso de la raíz de coseno alzado, t en periodos de símbolo; energía 1 por símbolo."""
    t = np.atleast_1d(np.asarray(t, dtype=float))
    h = np.empty_like(t)
    for i, x in enumerate(t):
        if abs(x) < 1e-12:
            h[i] = 1 - beta + 4 * beta / np.pi
        elif beta > 0 and abs(abs(x) - 1 / (4 * beta)) < 1e-9:
            h[i] = beta / np.sqrt(2) * ((1 + 2 / np.pi) * np.sin(np.pi / (4 * beta))
                                        + (1 - 2 / np.pi) * np.cos(np.pi / (4 * beta)))
        else:
            h[i] = (np.sin(np.pi * x * (1 - beta)) + 4 * beta * x * np.cos(np.pi * x * (1 + beta))) \
                / (np.pi * x * (1 - (4 * beta * x) ** 2))
    return h


def rrc_tomas(n=N, l=L, beta=BETA):
    """Las n tomas reales del RRC muestreado a l muestras por símbolo, centradas."""
    return rrc((np.arange(n) - (n - 1) / 2) / l, beta)


def disena(n=N, l=L, beta=BETA, frac=FRAC, pico=PICO, wc=WC):
    """Coeficientes enteros simétricos: el peor caso de la salida (suma de |c| de una fase) vale ≈ pico."""
    h = rrc_tomas(n, l, beta)
    l1 = max(np.sum(np.abs(h[p::l])) for p in range(l))
    c = [int(round(float(v) * pico * (1 << frac) / l1)) for v in h]
    c = [c[min(k, n - 1 - k)] for k in range(n)]
    assert max(abs(v) for v in c) < 1 << (wc - 1)
    return c


def escribe_hex(c, wc=WC, ruta=HEX):
    digitos = (wc + 3) // 4
    ruta.write_text("".join(f"{v & ((1 << wc) - 1):0{digitos}x}\n" for v in c))


def lee_hex(ruta=HEX, wc=WC):
    c = []
    for linea in Path(ruta).read_text().split():
        v = int(linea, 16)
        c.append(v - (1 << wc) if v >> (wc - 1) else v)
    return c


COEF = lee_hex() if HEX.exists() else None


def wa_minimo(c, wx=WX):
    """Bits de las sumas del FIR: |y| ≤ 2^(wx−1)·sum|c| < 2^(WA−1) (la cota L1 de 26a)."""
    return wx + (sum(abs(v) for v in c) - 1).bit_length()


def fir(x, c, frac, wo=WO):
    """El FIR de 26a, vectorizado: convolución exacta en int64, redondeo y saturación."""
    acc = np.convolve(np.asarray(x, dtype=np.int64), np.asarray(c, dtype=np.int64))[:len(x)]
    y = (acc + (1 << (frac - 1))) >> frac
    return np.clip(y, -(1 << (wo - 1)), (1 << (wo - 1)) - 1)


def mapea(d):
    """Gray: bit 1 → I, bit 0 → Q; 0 → +1, 1 → −1."""
    d = np.asarray(d, dtype=np.int64)
    return 1 - 2 * ((d >> 1) & 1), 1 - 2 * (d & 1)


def rellena(a, l=L):
    """Interpolación por l: cada símbolo seguido de l − 1 ceros."""
    x = np.zeros(len(a) * l, dtype=np.int64)
    x[::l] = a
    return x


def modula(d, c=None, l=L, frac=FRAC):
    """(i, q) enteros para los símbolos d (0…3): l muestras por símbolo, desde el primer símbolo."""
    c = COEF if c is None else c
    ai, aq = mapea(d)
    return fir(rellena(ai, l), c, frac), fir(rellena(aq, l), c, frac)


if __name__ == "__main__":
    c = disena()
    escribe_hex(c)
    print("coeficientes:", c)
    print("WA mínimo:", wa_minimo(c), "máximo:", max(abs(v) for v in c))
