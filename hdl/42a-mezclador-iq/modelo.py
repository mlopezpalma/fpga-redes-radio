"""Modelo de referencia de 42a-mezclador-iq (bit a bit igual que rtl/mezclador_iq.v y .vhd).

Enteros de Python. El oscilador local no se copia: es modelo.nco() de hdl/43a-nco.
i[k] = redondeo(x[k]·cos[k] / 2^15) y q[k] = redondeo(−x[k]·sen[k] / 2^15), con el
redondeo «sumar medio y desplazar» (hacia +∞ en los empates), en W + 1 bits.
"""
import importlib.util
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_r = Path(__file__).resolve().parent.parent / "43a-nco" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_43a_nco", _r)
NCO = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(NCO)

W = 12            # bits de la muestra
A = 16            # bits del NCO
R = A - 1         # bits que se quitan
LATENCIA = 6      # ciclos de x[k] a (i[k], q[k])


def mezcla(x, fcw):
    """x: lista de enteros de W bits con signo, una muestra por ciclo tras el reset."""
    s, c = NCO.nco(fcw, len(x))
    medio = 1 << (R - 1)
    i = [(int(xk) * int(ck) + medio) >> R for xk, ck in zip(x, c)]
    q = [(medio - int(xk) * int(sk)) >> R for xk, sk in zip(x, s)]
    return i, q


def tonos(n, frecs, amps, W=W):
    """Suma de cosenos (frecuencias en ciclos por muestra) cuantificada a W bits con signo."""
    tope = (1 << (W - 1)) - 1
    out = []
    for k in range(n):
        v = sum(a * math.cos(2 * math.pi * f * k) for f, a in zip(frecs, amps))
        out.append(max(-tope - 1, min(tope, round(v))))
    return out
