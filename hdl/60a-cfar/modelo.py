"""Modelo de referencia del detector de ocupación de 60a (bit a bit igual que rtl/cfar.v y rtl/cfar.vhd).

Entrada: un espectro de potencia acumulada S[k], k = 0…N−1, en orden natural (la salida del espectrómetro
de soluciones/28-e10: |X[k]|² sumado en 2^L tramas). CFAR de promedio de celdas (CA-CFAR) en cada bin
k = KMIN…KMAX:
    Y = S[k]                                         celda bajo prueba
    Z = Σ S[(k ± i) mod N],  i = G+1 … G+H           2H celdas de referencia, G de guarda a cada lado
    det[k] = 1  si  2^FT · Y > TQ · Z                el umbral es t = TQ/2^FT veces la suma Z
El canal c (1…C) ocupa los bins CB·c − 1, CB·c y CB·c + 1, y está ocupado si alguno detecta:
    mascara[c − 1] = det[CB·c − 1] | det[CB·c] | det[CB·c + 1]
Con la entrada real del ADC, S[N − k] = S[k]: el índice módulo N refleja los bins cercanos a 0 y a N/2.
"""
from math import comb

import numpy as np

N = 128          # puntos de la FFT
WP = 35          # bits de la potencia acumulada (2·16 + 3 del espectrómetro)
H = 4            # celdas de referencia a cada lado
G = 2            # celdas de guarda a cada lado
FT = 8           # bits fraccionarios del umbral
TQ = 87          # umbral: t = TQ/2^FT ≈ 0,34 (Pfa por bin ≈ 1e-3 con M = 8 y 2H = 8)
KMIN, KMAX = 1, 63
CB = 4           # bins por canal (canales de fs/32 con N = 128)
C = 15           # canales 1…15
M = 8            # tramas sumadas en cada espectro (2^L del espectrómetro)


def referencias(k, n=N, h=H, g=G):
    return [(k - g - i) % n for i in range(1, h + 1)] + [(k + g + i) % n for i in range(1, h + 1)]


def cfar(S, tq=TQ, ft=FT, n=N, h=H, g=G, kmin=KMIN, kmax=KMAX):
    """det[k] (lista de 0/1 para k = kmin…kmax) y Z de cada bin."""
    S = [int(v) for v in S]
    det, zs = [], []
    for k in range(kmin, kmax + 1):
        z = sum(S[r] for r in referencias(k, n, h, g))
        det.append(int((S[k] << ft) > tq * z))
        zs.append(z)
    return det, zs


def mascara(det, cb=CB, c=C, kmin=KMIN):
    """Bits de los canales 1…c (el bit c−1 es el canal c)."""
    d = {kmin + i: v for i, v in enumerate(det)}
    m = 0
    for ch in range(1, c + 1):
        if d.get(cb * ch - 1, 0) | d.get(cb * ch, 0) | d.get(cb * ch + 1, 0):
            m |= 1 << (ch - 1)
    return m


def ciclos_barrido(h=H, kmin=KMIN, kmax=KMAX):
    """Ciclos de reloj del barrido: 2H + 1 lecturas por bin."""
    return (2 * h + 1) * (kmax - kmin + 1)


# ---------------------------------------------------------------- teoría
def pfa(t, m=M, nr=2 * H):
    """Pfa de un bin con ruido blanco: Y ~ Gamma(m), Z ~ Gamma(nr·m), P(Y > t·Z).
    Pfa = Σ_{i<m} C(nr·m + i − 1, i) · t^i / (1 + t)^(nr·m + i)."""
    K = nr * m
    return sum(comb(K + i - 1, i) * t ** i / (1 + t) ** (K + i) for i in range(m))


def umbral(objetivo, m=M, nr=2 * H):
    """t que da la Pfa objetivo (bisección; Pfa decrece con t)."""
    a, b = 0.0, 10.0
    for _ in range(200):
        c = (a + b) / 2
        a, b = (c, b) if pfa(c, m, nr) > objetivo else (a, c)
    return (a + b) / 2


def espectro_ruido(rng, n_espectros, m=M, sigma2=1000.0, n=N):
    """Espectros de ruido para el banco: |X|² de bins gaussianos complejos enteros, sumado en m tramas,
    con la simetría de una entrada real (S[N−k] = S[k]; los bins 0 y N/2 son reales)."""
    out = []
    for _ in range(n_espectros):
        s = np.zeros(n, dtype=np.int64)
        for _ in range(m):
            re = np.round(rng.normal(0, np.sqrt(sigma2 / 2), n // 2 + 1)).astype(np.int64)
            im = np.round(rng.normal(0, np.sqrt(sigma2 / 2), n // 2 + 1)).astype(np.int64)
            im[0] = im[-1] = 0
            p = re * re + im * im
            s += np.concatenate([p, p[1:-1][::-1]])
        out.append(s)
    return out


if __name__ == "__main__":
    t = umbral(1e-3)
    print("t para Pfa = 1e-3:", t, "TQ =", round(t * (1 << FT)), "Pfa(TQ) =", pfa(TQ / (1 << FT)))
