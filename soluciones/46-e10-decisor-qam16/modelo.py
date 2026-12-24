"""Modelo del decisor 16-QAM (solución 41.10): bit alto = signo, bit bajo = |z| < umbral, por eje."""
import numpy as np

LATENCIA = 2


def decide(zi, zq, umbral):
    zi, zq = np.asarray(zi, dtype=np.int64), np.asarray(zq, dtype=np.int64)
    hi = lambda z: (z < 0).astype(np.int64)            # noqa: E731
    lo = lambda z: (np.abs(z) < umbral).astype(np.int64)  # noqa: E731
    return 8 * hi(zi) + 4 * lo(zi) + 2 * hi(zq) + lo(zq)
