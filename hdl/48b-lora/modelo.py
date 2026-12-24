"""Modelo de referencia de 48b-lora (bit a bit igual que rtl/chirp.v y rtl/lora_rx.v).

Chirp de LoRa con M = 2^SF muestras por símbolo, una por chip (muestreo a BW):
  - el símbolo s fija la frecuencia inicial: k[n] = (s + n) mod M, en pasos de BW/M;
  - la frecuencia, centrada, es (k − M/2)·BW/M; la fase, en unidades de 1/M de vuelta, acumula
    p[n+1] = (p[n] + k[n] − M/2) mod M, sin volver a cero entre símbolos (fase continua);
  - la salida es la tabla T[p] = round(32767·(cos, sen)(2πp/M)) de M palabras (rtl/chirp_sfSF.hex).
Receptor (dechirp): r[n] = x[n]·conj(c₀[n]), con c₀ el chirp de s = 0 del mismo generador;
  re = sat16((xr·cr + xi·ci + 2^14) >> 15), im = sat16((xi·cr − xr·ci + 2^14) >> 15);
  después la FFT de M puntos de 28a (escalada, modelo.fft) y el bin de mayor |X|² = re² + im²
  (el primero si hay empate): ese bin es el símbolo.
Uso: python modelo.py [SF]  → escribe rtl/chirp_sfSF.hex (SF = 7 por defecto).
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
_spec = importlib.util.spec_from_file_location(
    "modelo_28a", Path(__file__).resolve().parents[1] / "28a-fft" / "modelo.py")
FFT = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(FFT)

SF = 7
AMP = 32767


def tabla(sf=SF):
    p = np.arange(1 << sf)
    return (np.round(AMP * np.cos(2 * np.pi * p / (1 << sf))).astype(np.int64),
            np.round(AMP * np.sin(2 * np.pi * p / (1 << sf))).astype(np.int64))


def fases(simbolos, sf=SF):
    """Fase p[n] (en 1/M de vuelta) y frecuencia k[n] de todas las muestras de una ristra de símbolos."""
    M = 1 << sf
    p, ps, ks = 0, [], []
    for s in simbolos:
        for n in range(M):
            k = (s + n) % M
            ps.append(p)
            ks.append(k)
            p = (p + k - M // 2) % M
    return np.array(ps), np.array(ks)


def chirp(simbolos, sf=SF):
    """(re, im) enteros de los chirps de los símbolos, seguidos."""
    c, s = tabla(sf)
    p, _ = fases(simbolos, sf)
    return c[p], s[p]


def sat16(v):
    return np.minimum(np.maximum(v, -32768), 32767)


def dechirp(xr, xi, sf=SF):
    """Multiplica por el conjugado del chirp base (s = 0), con el redondeo del hardware."""
    n = len(xr) >> sf
    cr, ci = chirp([0] * n, sf)
    xr, xi = np.asarray(xr, dtype=np.int64), np.asarray(xi, dtype=np.int64)
    re = sat16((xr * cr + xi * ci + (1 << 14)) >> 15)
    im = sat16((xi * cr - xr * ci + (1 << 14)) >> 15)
    return re, im


def demodula(xr, xi, sf=SF):
    """Símbolos decididos y |X|² del pico, uno por bloque de M muestras."""
    M = 1 << sf
    re, im = dechirp(xr, xi, sf)
    sims, picos = [], []
    for b in range(len(re) // M):
        Xr, Xi = FFT.fft(re[b * M:(b + 1) * M], im[b * M:(b + 1) * M], N=M, W=16)
        p = Xr * Xr + Xi * Xi
        k = int(np.argmax(p))
        sims.append(k)
        picos.append(int(p[k]))
    return sims, picos


def con_ruido(simbolos, snr_db, semilla, amplitud=12000, sf=SF):
    """Chirps de amplitud dada más ruido gaussiano complejo con SNR por muestra snr_db, en enteros de 16 bits."""
    rng = np.random.default_rng(semilla)
    c, s = chirp(simbolos, sf)
    x = (c + 1j * s) * amplitud / AMP
    sigma = amplitud / np.sqrt(2 * 10 ** (snr_db / 10))
    x = x + sigma * (rng.standard_normal(len(x)) + 1j * rng.standard_normal(len(x)))
    lim = 23000      # |x| ≤ 32 767 en cada componente y en módulo
    return (np.clip(np.round(x.real), -lim, lim).astype(np.int64),
            np.clip(np.round(x.imag), -lim, lim).astype(np.int64))


if __name__ == "__main__":
    sf = int(sys.argv[1]) if len(sys.argv) > 1 else SF
    c, s = tabla(sf)
    txt = "".join(f"{(int(a) & 0xFFFF):04x}{(int(b) & 0xFFFF):04x}\n" for a, b in zip(c, s))
    (Path(__file__).parent / "rtl" / f"chirp_sf{sf}.hex").write_text(txt)
