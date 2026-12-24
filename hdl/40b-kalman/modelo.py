"""Modelo bit a bit de 40b-kalman: filtro de Kalman de dos estados (ángulo y sesgo del giróscopo).

Unidades: el ángulo se mide en «pasos del giróscopo», 1 LSB del giróscopo durante una muestra.
Con el MPU-6050 a ±250 °/s (131 LSB por °/s) y 100 muestras por segundo, 1 paso = 1/13 100 de grado.
Así la predicción no multiplica: θ⁻ = θ + w − b.

Formatos (enteros):
    θ, b    FS = 16 bits fraccionarios (θ en pasos, b en LSB del giróscopo)
    P       FP = 16 bits fraccionarios (pasos²), en WP = 48 bits con signo
    K0      Q0.KB, sin signo;  K1 con KB bits de magnitud y KB + SK fraccionarios
Predicción:  P00⁻ = P00 − 2·P01 + P11 + Q00,  P01⁻ = P01 − P11,  P11⁻ = P11 + Q11
Innovación:  y = z − θ⁻,  S = P00⁻ + R
Anomalía:    y²/S > GAMMA (o y fuera de 25 bits): no se corrige con esa medida, salvo que ya se hayan
             rechazado NREJ seguidas (si no, un cambio de verdad bloquearía el filtro para siempre)
Corrección:  K0 = P00⁻/S, K1 = P01⁻/S (división con resto, KB y KB + SK bits)
             θ = θ⁻ + K0·y,  b = b⁻ + K1·y,  P00 = P00⁻ − K0·P00⁻,  P01 = P01⁻ − K0·P01⁻,  P11 = P11⁻ − K1·P01⁻
Cada producto se redondea (suma de medio LSB y desplazamiento aritmético), igual que el RTL.
"""
import math
import random

FS, FP, WP = 16, 16, 48
KB, SK = 24, 4
WY = 25                      # bits del factor y del producto y·y de la prueba de anomalía
GAMMA = 16                   # umbral de y²/S: 4 desviaciones típicas
NREJ = 10                    # como mucho, 10 medidas rechazadas seguidas
# afinado para el MPU-6050 a 100 muestras/s (calculos/cap40.py lo deduce de la hoja de datos)
Q00 = 43                     # pasos² por muestra (ruido del giróscopo)
Q11 = 1024                   # en unidades de P (2^-FP pasos²): paseo aleatorio del sesgo (2^-6 LSB²)
R = 9_000_000                # pasos² (ruido del ángulo del acelerómetro)
P0 = 1 << 28                 # pasos²: incertidumbre inicial del ángulo
PB0 = 1 << 22                # LSB²: incertidumbre inicial del sesgo
LATENCIA_MAX = 90            # ciclos de val_ent a val_sal, como mucho


def red(v, s):
    """Redondeo de v·2^-s: suma medio LSB y desplaza (aritmético)."""
    return (v + (1 << (s - 1))) >> s if s > 0 else v


def divide(n, d, bits):
    """Cociente floor(n·2^bits / d) con 0 ≤ n < d: la división con resto bit a bit del RTL."""
    q, r = 0, n
    for _ in range(bits):
        r <<= 1
        q <<= 1
        if r >= d:
            r -= d
            q |= 1
    return q


def ajusta(v, bits):
    """Lo que guarda un registro de «bits» bits con signo (el RTL no satura P: el banco comprueba que no desborda)."""
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


class Kalman:
    def __init__(self, q00=Q00, q11=Q11, r=R, p0=P0, pb0=PB0, fp=FP, gamma=GAMMA, compuerta=True):
        self.q00, self.q11, self.r = q00 << fp, q11, r << fp
        self.p0, self.pb0, self.fp, self.gamma, self.compuerta = p0 << fp, pb0 << fp, fp, gamma, compuerta
        self.reset()

    def reset(self):
        self.th = self.b = self.nrech = 0
        self.p00, self.p01, self.p11 = self.p0, 0, self.pb0
        self.k0 = self.k1 = 0

    def paso(self, w, z):
        """Una muestra: w (giróscopo, LSB) y z (ángulo del acelerómetro, pasos). Devuelve (θ, b, anomalía)."""
        thp = ajusta(self.th + (w << FS) - self.b, 48)
        p00 = ajusta(self.p00 - 2 * self.p01 + self.p11 + self.q00, WP)
        p01 = ajusta(self.p01 - self.p11, WP)
        p11 = ajusta(self.p11 + self.q11, WP)
        y = ajusta((z << FS) - thp, 48)
        s = ajusta(p00 + self.r, WP)
        yi = y >> FS
        lim = 1 << (WY - 1)
        sat = not -lim <= yi < lim
        anom = sat or ((yi * yi) << self.fp) > self.gamma * s
        if anom and self.compuerta and self.nrech < NREJ:
            self.th, self.p00, self.p01, self.p11 = thp, p00, p01, p11
            self.nrech += 1
            return self.salida(True)
        self.nrech = 0
        self.k0 = divide(p00, s, KB)
        a = abs(p01)
        k1m = (1 << KB) - 1 if a >= s else min(divide(a, s, KB + SK), (1 << KB) - 1)
        self.k1 = -k1m if p01 < 0 else k1m
        self.th = ajusta(thp + red(self.k0 * y, KB), 48)
        self.b = ajusta(self.b + red(self.k1 * y, KB + SK), 48)
        self.p00 = ajusta(p00 - red(self.k0 * p00, KB), WP)
        self.p01 = ajusta(p01 - red(self.k0 * p01, KB), WP)
        self.p11 = ajusta(p11 - red(self.k1 * p01, KB + SK), WP)
        return self.salida(anom)

    def salida(self, anom):
        """Lo que da el RTL: θ entero (32 bits), b en Q16.16 (32 bits), anomalía y K0."""
        return ajusta(self.th >> FS, 32), ajusta(self.b, 32), int(anom), self.k0


# ---------------------------------------------------------------- estímulo para el banco (enteros, semilla fija)
def estimulo(n, semilla=35, sesgo=300, golpes=(), verdad=False):
    """(w, z) de n muestras: un balanceo de ±20° más un giro lento, giróscopo con sesgo y ruido,
    acelerómetro con ruido; en las muestras de «golpes», un pico de aceleración (ángulo falso de 30°).
    Con verdad=True devuelve también el ángulo verdadero de cada muestra, en pasos."""
    rng = random.Random(semilla)
    pasos_grado = 13100
    out, ang, angs = [], 0.0, []
    for k in range(n):
        vel = 20 * 2 * math.pi * 0.5 * math.cos(2 * math.pi * 0.5 * k / 100) + 5.0   # °/s
        ang += vel / 100
        w = round(vel * 131 + sesgo + rng.gauss(0, 6.55))
        z = round(ang * pasos_grado + rng.gauss(0, 3000))
        if k in golpes:
            z += 30 * pasos_grado
        out.append((max(-32768, min(32767, w)), z))
        angs.append(ang * pasos_grado)
    return (out, angs) if verdad else out
