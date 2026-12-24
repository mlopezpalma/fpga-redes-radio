"""Modelo del NCO con desfase (ejercicio 38.9): el de 43a-nco más un desfase de P bits."""
import numpy as np

LATENCIA = 4


def tabla_cuarto(P=12, A=16):
    m = 1 << (P - 2)
    k = np.arange(m)
    return np.round((2 ** (A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)


def nco(fcw, desfase, n, N=32, P=12, A=16):
    t = tabla_cuarto(P, A)
    m = P - 2

    def una(p):
        cuad, idx = p >> m, p & ((1 << m) - 1)
        if cuad & 1:
            idx = (1 << m) - 1 - idx
        v = int(t[idx])
        return -v if cuad & 2 else v
    ps = [((k * fcw % (1 << N)) >> (N - P)) + desfase for k in range(1, n + 1)]
    ps = [p % (1 << P) for p in ps]
    return (np.array([una(p) for p in ps]),
            np.array([una((p + (1 << m)) % (1 << P)) for p in ps]))
