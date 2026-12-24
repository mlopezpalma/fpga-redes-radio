"""Modelo del ejercicio 1.9: PWM con brillo cuadrático b²/2^W (enteros)."""


def brillo_q(cuenta, N, W):
    m = (1 << W) - 1
    rampa = (cuenta >> (N - 1 - W)) & m
    b = (~rampa & m) if (cuenta >> (N - 1)) & 1 else rampa
    return (b * b) >> W


def salidas(n, N=12, W=4):
    return [int((k % (1 << N)) & ((1 << W) - 1) < brillo_q(k % (1 << N), N, W)) for k in range(n)]
