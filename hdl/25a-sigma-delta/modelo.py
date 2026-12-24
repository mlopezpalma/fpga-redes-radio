"""Modelo de referencia del DAC sigma-delta de 1 bit (bit a bit igual que rtl/sigma_delta.v y .vhd).

Orden 1:  v[n] = ±2^(W-1) según el signo de w1[n];  w1[n+1] = w1[n] + x[n] - v[n]
Orden 2:  v[n] = ±2^(W-1) según el signo de w2[n];  w1[n+1] = w1[n] + x[n] - v[n]
                                                     w2[n+1] = w2[n] + w1[n] - 2 v[n]
Salida y[n] = 1 si el integrador de la salida es ≥ 0.  V(z) = z^-L X(z) + (1 - z^-1)^L E(z).
Los integradores tienen W + G bits y dan la vuelta en complemento a dos, como el hardware.
"""
import numpy as np

LATENCIA = 1   # la muestra x[n] entra en el integrador en el flanco n; y es la salida del registro


def envuelve(v, bits):
    m = 1 << bits
    return ((v + (m >> 1)) % m) - (m >> 1)


def sigma_delta(x, W=16, ORDEN=2, G=5, estados=False):
    """Lista de bits y[n] para la lista de entradas x[n] (enteros con signo de W bits), desde el reset.
    y[0] es la salida con los integradores a cero (1, porque 0 ≥ 0)."""
    fs = 1 << (W - 1)
    bi = W + G
    w1 = w2 = 0
    y, e1, e2 = [], [], []
    for xn in x:
        s = w2 if ORDEN == 2 else w1
        yn = 1 if s >= 0 else 0
        v = fs if yn else -fs
        y.append(yn)
        e1.append(w1)
        e2.append(w2)
        if ORDEN == 2:
            w1, w2 = envuelve(w1 + int(xn) - v, bi), envuelve(w2 + w1 - 2 * v, bi)
        else:
            w1 = envuelve(w1 + int(xn) - v, bi)
    if estados:
        return y, e1, e2
    return y


def seno(n, amp, ciclos, W=16):
    """Seno de amplitud relativa amp (fracción del fondo de escala) redondeado a W bits."""
    k = np.arange(n)
    return [int(v) for v in np.round(amp * ((1 << (W - 1)) - 1) * np.sin(2 * np.pi * ciclos * k / n))]
