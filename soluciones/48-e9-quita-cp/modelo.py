"""Modelo del ejercicio 43.9: quita el prefijo cíclico y hace la FFT de 64 puntos de 28a (bit a bit)."""
import importlib.util
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HDL = Path(__file__).resolve().parents[2] / "hdl"


def _carga(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, HDL / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


FFT = _carga("28a-fft", "modelo_28a")
OFDM = _carga("48a-ofdm", "modelo_48a")
N, CP = OFDM.N, OFDM.CP


def recibe(re, im):
    """(re, im) de símbolos con prefijo → lista de (Yr, Yi), uno por símbolo."""
    re = np.asarray(re).reshape(-1, N + CP)[:, CP:]
    im = np.asarray(im).reshape(-1, N + CP)[:, CP:]
    return [FFT.fft(r, i, N=N, W=16) for r, i in zip(re, im)]


def decide(Yr, Yi):
    """Los 48 datos QPSK de un símbolo (bit 1: I < 0; bit 0: Q < 0)."""
    return [(2 if Yr[k] < 0 else 0) | (1 if Yi[k] < 0 else 0) for k in OFDM.DATOS]
