"""Modelo del Viterbi con K = 5 (generadores 23 y 35, octal) del ejercicio 32.9: el de hdl/37b-viterbi
con otros parámetros. PEN = (K − 1)·2·7 + 1 = 57; la dispersión llega a PEN + K·λmax = 127 < 2^7: W = 8."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_37b", Path(__file__).resolve().parents[2] / "hdl" / "37b-viterbi" / "modelo.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)

K, G0, G1, Q, W, A = 5, 0o23, 0o35, 3, 8, 8
LMAX = (1 << Q) - 1


def codifica(bits):
    return B.codifica(bits, K, G0, G1)


def viterbi(r0s, r1s):
    return B.viterbi(r0s, r1s, K, G0, G1, Q, W)


cuantifica = B.cuantifica
