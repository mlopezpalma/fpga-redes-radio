"""Modelo de referencia de 39b-svpwm, bit a bit igual que rtl/svpwm.v.

Entrada: (valfa, vbeta) con signo de W bits, en fracción del bus: 2^(W-1)
es V_dc. Salida: tres comparaciones de 0 a 2^B y el PWM centrado.
También la SVPWM «de libro», por sectores y tiempos, en coma flotante,
para comprobar que la inyección de secuencia cero da lo mismo.
"""
import math

W, B = 16, 11
C3 = round(math.sqrt(3) / 2 * (1 << 16))     # 56756
LATENCIA = 6                                 # de val_ent a val_sal


def comparaciones(valfa, vbeta, w=W, b=B):
    """(ca, cb, cc) de 0 a 2^b: la fracción del periodo en alto es c/2^b."""
    s, m = w - 1 - b, 1 << b
    t = (C3 * vbeta + (1 << 15)) >> 16
    h = valfa >> 1
    v = (valfa, t - h, -t - h)               # Clarke inversa
    v0 = -((max(v) + min(v)) >> 1)           # secuencia cero
    out = []
    for vx in v:
        c = ((vx + v0 + (1 << (s - 1))) >> s) + (m >> 1)
        out.append(min(max(c, 0), m))
    return tuple(out)


def periodo(c, b=B):
    """Salida PWM de una rama en un periodo: portadora 0 … M−1, M−1 … 0."""
    m = 1 << b
    portadora = list(range(m)) + list(range(m - 1, -1, -1))
    return [1 if p < c else 0 for p in portadora]


ESTADOS = [(1, 0, 0), (1, 1, 0), (0, 1, 0), (0, 1, 1), (0, 0, 1), (1, 0, 1)]


def sectores(valfa, vbeta, w=W):
    """SVPWM por sectores: (sector, T1, T2, T0 y ciclos da, db, dc).

    T1 y T2 son las fracciones del periodo en los vectores activos que
    limitan el sector; T0 se reparte a partes iguales entre 000 y 111.
    """
    vdc = 1 << (w - 1)
    mod = math.hypot(valfa, vbeta) / vdc
    ang = math.atan2(vbeta, valfa) % (2 * math.pi)
    s = min(int(ang // (math.pi / 3)), 5)
    g = ang - s * math.pi / 3
    t1 = math.sqrt(3) * mod * math.sin(math.pi / 3 - g)
    t2 = math.sqrt(3) * mod * math.sin(g)
    t0 = 1 - t1 - t2
    e1, e2 = ESTADOS[s], ESTADOS[(s + 1) % 6]
    d = tuple(t1 * a + t2 * b + t0 / 2 for a, b in zip(e1, e2))
    return s, t1, t2, t0, d
