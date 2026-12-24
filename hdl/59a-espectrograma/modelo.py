"""Modelo bit a bit de 59a-espectrograma: espectrograma mel logarítmico en flujo con la FFT de 28a.

Cada trama de N = 256 muestras x (16 bits con signo, fs = 12 kHz, sin solape):
    v[n]  = (x[n]·h[n] + 2^14) >> 15          h = ventana de Hann periódica en Q1.15 (h[N/2] = 32768)
    X[k]  = fft(v)                             la de 28a (N = 256, W = 16, todas las etapas escaladas: X/N)
    p[k]  = re[k]² + im[k]²                    k = 0 … N/2 - 1 (la otra mitad es la conjugada)
    E[b]  = Σ p[k], k en la banda b            NB = 16 bandas contiguas en escala mel (tabla de bins)
    L[b]  = min(8·kb + 3 bits de mantisa, 255) log2 de Mitchell de E en octavos (0 si E = 0)
Salen NB valores de 8 bits por trama, banda a banda. Los >> son aritméticos.
Uso: python modelo.py → escribe rtl/hann.hex, rtl/bandas.hex y rtl/tablas_pkg.vhd.
"""
import importlib.util
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("modelo_28a", AQUI.parent / "28a-fft" / "modelo.py")
FFT = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(FFT)

FS = 12000          # muestras por segundo
N = 256             # puntos de la FFT y muestras por trama
NB = 16             # bandas mel
F_MIN = 100.0       # borde inferior de la primera banda (Hz)
LMAX = 255


def mel(f):
    return 2595.0 * np.log10(1.0 + np.asarray(f, float) / 700.0)


def mel_inv(m):
    return 700.0 * (10.0 ** (np.asarray(m, float) / 2595.0) - 1.0)


def bordes(nb=NB, n=N, fs=FS, f_min=F_MIN):
    """Bin inicial de cada banda y el final (exclusivo): nb + 1 enteros crecientes, el último N/2."""
    m = np.linspace(mel(f_min), mel(fs / 2), nb + 1)
    k = np.round(mel_inv(m) * n / fs).astype(int)
    k[-1] = n // 2
    for i in range(1, nb + 1):          # al menos un bin por banda
        k[i] = max(k[i], k[i - 1] + 1)
    return k


BORDES = bordes()


def hann(n=N):
    return [int(round(32768 * 0.5 * (1 - math.cos(2 * math.pi * i / n)))) for i in range(n)]


HANN = hann()


def tabla_bandas(k=BORDES, n=N):
    """Por cada bin k < N/2: (dentro, primero, ultimo, banda)."""
    t = []
    for b in range(n // 2):
        if b < k[0]:
            t.append((0, 0, 0, 0))
            continue
        j = int(np.searchsorted(k, b, side="right") - 1)
        t.append((1, int(b == k[j]), int(b == k[j + 1] - 1), j))
    return t


def log2m(v):
    """log2 de Mitchell en octavos, saturado a 8 bits (0 para v = 0)."""
    if v <= 0:
        return 0
    k = v.bit_length() - 1
    return min(8 * k + (((v << 3) >> k) & 7), LMAX)


def trama(x):
    """Las NB energías logarítmicas de una trama de N muestras enteras."""
    v = (np.asarray(x, np.int64) * np.array(HANN, np.int64) + (1 << 14)) >> 15
    re, im = FFT.fft(v, np.zeros(N, np.int64), N=N, W=16, escala=-1)
    p = re[:N // 2] ** 2 + im[:N // 2] ** 2
    return [log2m(int(p[BORDES[b]:BORDES[b + 1]].sum())) for b in range(NB)]


def espectrograma(x):
    """Muestras enteras → matriz (tramas, NB) de enteros de 0 a 255; se descarta la trama incompleta."""
    x = np.asarray(x, np.int64)
    nt = len(x) // N
    return np.array([trama(x[t * N:(t + 1) * N]) for t in range(nt)], np.int64).reshape(nt, NB)


def latencia_muestras(k=N // 2 - 1):
    """Muestras de entrada desde la muestra n de una trama hasta que sale el bin n (la de 28a)."""
    return FFT.latencia(N)


def escribe(rtl=AQUI / "rtl"):
    (rtl / "hann.hex").write_text("".join(f"{v:05x}\n" for v in HANN))
    tb = tabla_bandas()
    (rtl / "bandas.hex").write_text("".join(f"{(d << 6) | (p << 5) | (u << 4) | b:02x}\n"
                                            for d, p, u, b in tb))
    lin = ["-- Tablas de 59a-espectrograma (las escribe modelo.py; las mismas cifras que rtl/*.hex)",
           "library ieee;", "use ieee.std_logic_1164.all;", "", "package tablas_pkg is",
           "  type tabla_h is array (0 to 255) of natural range 0 to 32768;",
           "  type tabla_b is array (0 to 127) of std_logic_vector(6 downto 0);",
           "  constant HANN : tabla_h := ("]
    for i in range(0, N, 8):
        lin.append("    " + ", ".join(str(v) for v in HANN[i:i + 8]) + ("," if i + 8 < N else ");"))
    lin.append("  constant BANDAS : tabla_b := (")
    cuerpo = [f'"{(d << 6) | (p << 5) | (u << 4) | b:07b}"' for d, p, u, b in tb]
    for i in range(0, len(cuerpo), 8):
        lin.append("    " + ", ".join(cuerpo[i:i + 8]) + ("," if i + 8 < len(cuerpo) else ");"))
    lin += ["end package;", ""]
    (rtl / "tablas_pkg.vhd").write_text("\n".join(lin))


if __name__ == "__main__":
    escribe()
    print("bordes (bins):", BORDES.tolist())
    print("bordes (Hz):", [round(v * FS / N) for v in BORDES])
