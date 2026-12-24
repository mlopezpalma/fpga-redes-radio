"""Modelo de referencia del demodulador QPSK de 46b (bit a bit igual que rtl/demod_qpsk.v).

Filtro adaptado: el FIR de 26a (hdl/26a-fir) con el mismo RRC del modulador de 46a, en Q1.17, en cada rama.
Sincronía perfecta: el instante de decisión es fijo, la muestra n del filtro con n ≡ FASE (mod L), contada
desde la primera muestra que entra. El capítulo 47 sustituye ese contador por la recuperación de reloj.
Decisión QPSK por el signo: d = 2·(zi < 0) + (zq < 0), el inverso del mapeo Gray de 46a.
Uso: python modelo.py  → escribe rtl/rrc_rx.hex.
"""
import importlib.util
from pathlib import Path

import numpy as np


def _mod():
    ruta = Path(__file__).resolve().parents[1] / "46a-mod-qpsk" / "modelo.py"
    spec = importlib.util.spec_from_file_location("modelo_46a", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _mod()
L, N = MOD.L, MOD.N
WX = 16          # bits de la entrada (I o Q del ADC o del modulador)
WC = 18          # bits de los coeficientes
FRAC = 17        # Q1.17
WO = 16          # bits de la salida del filtro
Z1 = 8192        # valor de la muestra de decisión para un símbolo aislado (+1)
FASE = 0         # (N − 1)/2 + (N − 1)/2 = 24 ≡ 0 (mod 4): el pico de la cascada
RETARDO = (N - 1) // L   # símbolos de retardo de la cascada: la decisión k es el símbolo k − 6
HEX = Path(__file__).parent / "rtl" / "rrc_rx.hex"


def disena(ctx=None):
    """RRC del receptor: z = Z1 en el instante de decisión de un símbolo aislado."""
    ctx = MOD.COEF if ctx is None else ctx
    h = MOD.rrc_tomas()
    g = Z1 * (1 << MOD.FRAC) * (1 << FRAC) / float(np.dot(ctx, h))
    c = [int(round(float(v) * g)) for v in h]
    c = [c[min(k, N - 1 - k)] for k in range(N)]
    assert max(abs(v) for v in c) < 1 << (WC - 1)
    return c


COEF = MOD.lee_hex(HEX, WC) if HEX.exists() else None


def filtra(i, q, c=None):
    c = COEF if c is None else c
    return MOD.fir(i, c, FRAC, WO), MOD.fir(q, c, FRAC, WO)


def demod(i, q, c=None, fase=FASE):
    """(zi, zq, d): muestras de decisión y símbolos, una por cada n ≡ fase (mod L)."""
    yi, yq = filtra(i, q, c)
    zi, zq = yi[fase::L], yq[fase::L]
    return zi, zq, 2 * (zi < 0) + (zq < 0)


def canal(i, q, ebn0_db, rng, bits=2, ctx=None):
    """Suma ruido blanco gaussiano con la Eb/N0 pedida; redondea y satura a 16 bits como un ADC.
    Energía por símbolo: E|a|²·sum(g²), con g = ctx/2^FRAC la respuesta del modulador a un impulso."""
    ctx = MOD.COEF if ctx is None else ctx
    g = np.asarray(ctx, dtype=float) / (1 << MOD.FRAC)
    es = 2.0 * np.sum(g ** 2)                     # QPSK: |a|² = 2
    n0 = es / bits / 10 ** (ebn0_db / 10)
    s = np.sqrt(n0 / 2)
    lim = (1 << (WX - 1)) - 1
    ri = np.clip(np.round(i + s * rng.standard_normal(len(i))), -lim - 1, lim).astype(np.int64)
    rq = np.clip(np.round(q + s * rng.standard_normal(len(q))), -lim - 1, lim).astype(np.int64)
    return ri, rq


def errores_de_bit(tx, rx):
    """Bits distintos entre dos listas de símbolos de 2 bits."""
    x = np.asarray(tx, dtype=np.int64) ^ np.asarray(rx, dtype=np.int64)
    return int(np.sum((x & 1) + (x >> 1)))


if __name__ == "__main__":
    c = disena()
    MOD.escribe_hex(c, WC, HEX)
    print("coeficientes:", c)
    print("WA mínimo:", MOD.wa_minimo(c, WX), "máximo:", max(abs(v) for v in c))
