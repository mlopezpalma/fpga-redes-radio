"""Captura IQ con la ADALM-PLUTO desde el PC (pyadi-iio) y mide el espectro.

    python pluto_rx.py [frecuencia_Hz] [muestras_por_segundo] [muestras]
Por defecto, 1090 MHz y 2 MS/s: la banda de ADS-B (solo recepción).
Comprobar en la placa: no se ha ejecutado al escribir el libro.
"""
import sys

import adi            # pyadi-iio
import numpy as np

f_lo = float(sys.argv[1]) if len(sys.argv) > 1 else 1090e6
fs = float(sys.argv[2]) if len(sys.argv) > 2 else 2e6
n = int(sys.argv[3]) if len(sys.argv) > 3 else 1 << 16

sdr = adi.Pluto("ip:192.168.2.1")      # o «usb:» con libiio
sdr.rx_lo = int(f_lo)
sdr.sample_rate = int(fs)
sdr.rx_rf_bandwidth = int(fs)
sdr.gain_control_mode_chan0 = "slow_attack"
sdr.rx_buffer_size = n

sdr.rx()                               # descarta un búfer tras cambiar ajustes
x = sdr.rx()                           # complejos I + jQ (escala de 12 bits)
np.save("captura.npy", x)

ventana = np.hanning(n)
X = np.fft.fftshift(np.fft.fft(x * ventana))
p = 20 * np.log10(np.abs(X) / (2047 * ventana.sum()) + 1e-12)
f = np.fft.fftshift(np.fft.fftfreq(n, 1 / fs))
pot = 10 * np.log10(np.mean(np.abs(x) ** 2) / 2047**2)
print(f"potencia media: {pot:.1f} dBFS")
print(f"raya mayor: {p.max():.1f} dBFS en {f[p.argmax()] / 1e3:+.1f} kHz")
m = np.abs(x)
umbral = 4 * np.median(m)              # ADS-B: pulsos muy por encima del ruido
print(f"pulsos: {np.sum((m[1:] > umbral) & (m[:-1] <= umbral))}")
