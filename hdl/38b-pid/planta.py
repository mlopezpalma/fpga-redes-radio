"""Planta del lazo: motor de CC Faulhaber 2342S024CR con encoder IE3-1024, alimentado a 24 V por PWM.

Datos de las hojas de Faulhaber (2342 ... CR, edición 2026-07-28; IE3-1024, edición 2026-10-01):
R = 7,14 Ω, L = 264 µH, kM = 28,6 mNm/A, J = 5,8 g·cm² (+ 0,08 g·cm² del imán del encoder),
par de rozamiento 0,99 mNm. La simulación es en coma flotante: es la física, no el hardware.
El banco la usa para cerrar el lazo con el PID de rtl/ y calculos/cap38.py para la teoría.
"""
import math

import numpy as np
from scipy.linalg import expm

MOTOR = dict(R=7.14, L=264e-6, k=28.6e-3, J=(5.8 + 0.08) * 1e-7, tf=0.99e-3)
VBUS, N_LINEAS, UMAX = 24.0, 1024, 1000


def matrices(R, L, k, J, h, b=0.0):
    """Discretización exacta (retención de orden cero) del estado (i, ω, θ) con entradas (V, τ) en un paso h."""
    A = np.array([[-R / L, -k / L, 0.0], [k / J, -b / J, 0.0], [0.0, 1.0, 0.0]])
    B = np.array([[1 / L, 0.0], [0.0, -1 / J], [0.0, 0.0]])
    M = np.zeros((5, 5))
    M[:3, :3], M[:3, 3:] = A, B
    E = expm(M * h)
    return E[:3, :3], E[:3, 3:]


class Motor:
    """Motor con rozamiento seco; paso(u) aplica V = VBUS·u/UMAX durante T y devuelve la medida por cuenta."""

    def __init__(self, T=1e-3, sub=50, carga=1.0, rozamiento=True, **cambios):
        m = {**MOTOR, **cambios}
        m["J"] *= carga
        self.m, self.T, self.sub = m, T, sub
        self.Ad, self.Bd = matrices(m["R"], m["L"], m["k"], m["J"], T / sub)
        self.x = np.zeros(3)
        self.roz = m["tf"] if rozamiento else 0.0
        self.cuentas = 0

    def flancos(self):
        return math.floor(self.x[2] * 4 * N_LINEAS / (2 * math.pi))

    def paso(self, u):
        V = VBUS * u / UMAX
        for _ in range(self.sub):
            w = self.x[1]
            par_motor = self.m["k"] * self.x[0]
            if abs(w) > 1e-3:
                tau = self.roz * math.copysign(1.0, w)
            else:                       # parado: el rozamiento seco aguanta hasta su límite
                tau = max(-self.roz, min(self.roz, par_motor))
            self.x = self.Ad @ self.x + self.Bd @ np.array([V, tau])
        n = self.flancos()
        med, self.cuentas = n - self.cuentas, n
        return med


def lineal(T=1e-3, carga=1.0):
    """Polo a y ganancia b del modelo de primer orden muestreado: med[n+1] = a·med[n] + b·u[n] (flancos/muestra)."""
    m = MOTOR
    tau_m = m["R"] * m["J"] * carga / m["k"] ** 2
    K = VBUS / UMAX / m["k"] * 4 * N_LINEAS / (2 * math.pi) * T
    a = math.exp(-T / tau_m)
    return a, K * (1 - a), K, tau_m
