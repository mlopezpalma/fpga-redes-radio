"""Modelo del ejercicio 37.10: mezclador complejo con el NCO de 43a (bit a bit igual que rtl/)."""
import importlib.util
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_r = Path(__file__).resolve().parents[2] / "hdl" / "43a-nco" / "modelo.py"
_spec = importlib.util.spec_from_file_location("modelo_43a_nco", _r)
NCO = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(NCO)

W, R, LATENCIA = 12, 15, 6


def mezcla(xi, xq, fcw):
    s, c = NCO.nco(fcw, len(xi))
    m = 1 << (R - 1)
    yi = [(a * int(ck) + b * int(sk) + m) >> R for a, b, ck, sk in zip(xi, xq, c, s)]
    yq = [(b * int(ck) - a * int(sk) + m) >> R for a, b, ck, sk in zip(xi, xq, c, s)]
    return yi, yq
