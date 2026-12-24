"""Modelo del ejercicio 23.10: espectros |X|² acumulados de 2^L tramas, con la FFT bit a bit de hdl/28a-fft."""
import importlib.util
from pathlib import Path

import numpy as np

_p = Path(__file__).resolve().parents[2] / "hdl" / "28a-fft" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_28a", _p)
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)
fft, latencia = _m.fft, _m.latencia


def espectros(tramas, N=64, L=2):
    """Lista de espectros acumulados: uno por cada grupo completo de 2^L tramas."""
    pot = []
    for xr, xi in tramas:
        Xr, Xi = fft(xr, xi, N=N)
        pot.append(Xr.astype(np.int64) ** 2 + Xi.astype(np.int64) ** 2)
    g = 1 << L
    return [sum(pot[j:j + g]) for j in range(0, len(pot) - g + 1, g)]
