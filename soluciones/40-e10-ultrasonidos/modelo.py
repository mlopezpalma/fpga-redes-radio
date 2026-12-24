"""Modelo de 40-e10-ultrasonidos: mide el eco de un HC-SR04 y da la distancia en milímetros.

d = c·t/2 con c = 331·√(1 + T/273) m/s (OpenStax, University Physics I, ec. 17.7) a T = 20 °C.
Con N ciclos de reloj de eco: d_mm = redondeo(N·M·2^-S), M = redondeo(c·1000/(2·F_CLK)·2^S).
"""
import math

F_CLK = 27_000_000            # reloj de la Tang Nano 20K
S = 20
T_C = 20
C = 331 * math.sqrt(1 + T_C / 273)            # m/s
M = round(C * 1000 / (2 * F_CLK) * (1 << S))  # mm por ciclo, con S bits fraccionarios
T_DISP = 10 * F_CLK // 1_000_000              # 10 µs de disparo
PERIODO = 60 * F_CLK // 1000                  # una medida cada 60 ms
TMAX = 25 * F_CLK // 1000                     # 25 ms de eco: fuera de alcance
FUERA = 0xFFFF


def distancia(n):
    """Lo que da el circuito para un eco de n ciclos (n ≥ 1)."""
    if n >= TMAX:
        return FUERA
    return min(FUERA - 1, (n * M + (1 << (S - 1))) >> S)


if __name__ == "__main__":
    print(f"c = {C:.2f} m/s, M = {M}, T_DISP = {T_DISP}, PERIODO = {PERIODO}, TMAX = {TMAX}")
