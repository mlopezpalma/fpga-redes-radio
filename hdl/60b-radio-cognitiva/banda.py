"""Banda sintética de 60b: varias señales de los capítulos 45, 46 y 48 en canales de fs/32, con ruido.

La banda es la salida real de un ADC de 12 bits a fs (una muestra por ciclo del diseño):
  x[n] = round( Σ_s √2·A_s·Re{ b_s[n]·e^(j2π·j_s·n/32) } + ruido ),  saturada a ±2047
  - b_s: la señal s en banda base, de potencia 1, a la tasa del canal fb = fs/32, interpolada ×32;
  - j_s: el canal (1…15); su centro es j_s·fs/32, el bin 4·j_s de una FFT de 128 puntos;
  - ruido blanco gaussiano real de desviación SIGMA LSB en toda la banda (0 a fs/2);
  - A_s² = SNR·SIGMA²/16: la SNR se mide en el ancho de un canal, fb = fs/32 (1/16 de fs/2).
Las cinco clases, con los modelos de su capítulo (por su ruta, sin copiarlos):
  AM   (40): doble banda con portadora, 1 + m·a[n], con a[n] tres tonos de audio;
  FM   (40): fase 2π·Σ Δ·a[n], desviación de pico Δ de 0,05 a 0,1 de fb;
  QPSK (41): modula() de 46a: RRC con β = 0,35 y 4 muestras por símbolo;
  OFDM (43): ofdm() de 48a (64 subportadoras, CP de 16) a fb/2, interpolada ×2;
  LoRa (43): chirp() de 48b con SF = 7 a fb/2, interpolada ×2.
Todo con un generador de NumPy de semilla fija: la banda es reproducible.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

sys.dont_write_bytecode = True
HDL = Path(__file__).resolve().parents[1]
CLASES = ["AM", "FM", "QPSK", "OFDM", "LoRa"]
D = 32            # fs / fb: el diezmado del DDC de 44a
CANALES = 15      # canales 1…15 (el 0 y el 16 caen en continua y en fs/2)
SIGMA = 32        # ruido del ADC, en LSB
XMAX = 2047       # ADC de 12 bits


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno[:3]}", HDL / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


QPSK = _modelo("46a-mod-qpsk")
OFDM = _modelo("48a-ofdm")
LORA = _modelo("48b-lora")


def _audio(n, rng):
    """Tres tonos de 0,005 a 0,05 de fb, de pico 1."""
    t = np.arange(n)
    a = sum(np.cos(2 * np.pi * rng.uniform(0.005, 0.05) * t + rng.uniform(0, 2 * np.pi)) for _ in range(3))
    return a / np.max(np.abs(a))


def base(clase, n, rng):
    """n muestras complejas de la clase a la tasa fb, potencia 1 y fase de portadora al azar."""
    if clase == "AM":
        x = 1 + rng.uniform(0.5, 0.9) * _audio(n, rng)
    elif clase == "FM":
        x = np.exp(2j * np.pi * np.cumsum(rng.uniform(0.05, 0.1) * _audio(n, rng)))
    elif clase == "QPSK":
        ns = n // QPSK.L + 16
        i, q = QPSK.modula(rng.integers(0, 4, ns).tolist())
        x = (np.asarray(i, float) + 1j * np.asarray(q, float))[QPSK.N:QPSK.N + n]
    elif clase == "OFDM":
        nsim = n // (2 * (OFDM.N + OFDM.CP)) + 2
        re, im = OFDM.ofdm(rng.integers(0, 4, nsim * len(OFDM.DATOS)).tolist())
        o = rng.integers(0, OFDM.N + OFDM.CP)
        x = resample_poly((re + 1j * im).astype(complex)[o:], 2, 1)[:n]
    else:
        nsim = n // 256 + 2
        re, im = LORA.chirp(rng.integers(0, 128, nsim).tolist())
        o = rng.integers(0, 128)
        x = resample_poly((re + 1j * im).astype(complex)[o:], 2, 1)[:n]
    x = x * np.exp(2j * np.pi * rng.random())
    return x / np.sqrt(np.mean(np.abs(x) ** 2))


def banda(senales, n, rng, sigma=SIGMA):
    """Muestras enteras del ADC (n) para senales = [(clase, canal, snr_db), ...]."""
    t = np.arange(n)
    x = sigma * rng.standard_normal(n)
    for clase, j, snr in senales:
        nb = n // D + 8
        b = resample_poly(base(clase, nb, rng), D, 1)[:n]          # interpolación ×32 (FIR de Kaiser)
        amp = np.sqrt(10 ** (snr / 10) * sigma ** 2 / 16)
        x += np.sqrt(2) * amp * np.real(b * np.exp(2j * np.pi * j * t / D))
    return np.clip(np.round(x), -XMAX - 1, XMAX).astype(np.int64)


def reparto(rng, n_senales, snrs, clases=CLASES, canales=range(2, CANALES)):
    """n_senales en canales distintos y no contiguos (el CFAR de 60a se enmascara con un vecino)."""
    libres = list(canales)
    elegidos = []
    while len(elegidos) < n_senales:
        j = int(rng.choice(libres))
        elegidos.append(j)
        libres = [c for c in libres if abs(c - j) > 1]
    return [(str(rng.choice(clases)), j, float(rng.choice(snrs))) for j in sorted(elegidos)]
