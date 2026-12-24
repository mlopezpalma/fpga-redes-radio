"""Modelo de referencia de 25b-adc-paralelo (valores bit a bit iguales que rtl/adc_paralelo.v).

Recibe la lista de palabras que el ADC pone en sus patillas (una por flanco de su reloj) y sus OTR, y devuelve
las muestras en complemento a dos, las sumas de bloques de 2^K y la cuenta de recortes.
"""
import numpy as np


def a_c2(d, W=12, binario=True):
    """Binario natural (0 … 2^W − 1) a complemento a dos: invertir el MSB es restar 2^(W−1)."""
    if binario:
        return d - (1 << (W - 1))
    return d - (1 << W) if d >> (W - 1) else d


def adc(palabras, otrs, W=12, K=4, binario=True):
    muestras = [a_c2(int(d), W, binario) for d in palabras]
    bloque = 1 << K
    sumas = [sum(muestras[i:i + bloque]) for i in range(0, len(muestras) - bloque + 1, bloque)]
    recortes = min(sum(int(o) for o in otrs), 0xFFFF)
    return muestras, sumas, recortes


def cuantifica(v, W=12):
    """ADC ideal de W bits en binario natural: v en [−1, 1) del fondo de escala; satura y da el OTR."""
    c = np.floor((np.asarray(v) + 1) * (1 << (W - 1)))
    otr = (c < 0) | (c > (1 << W) - 1)
    return np.clip(c, 0, (1 << W) - 1).astype(np.int64), otr
