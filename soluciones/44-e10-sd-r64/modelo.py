"""Modelo del ejercicio 39.10: el de 44b (por su ruta) con R = 64, N = 2 y WOUT = 12.
B = 2 + 2·6 = 14 bits; la salida para el 100 % de unos es 64²/2² = 1024."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_44b_e10", Path(__file__).resolve().parents[2] / "hdl" / "44b-sd-lvds" / "modelo.py")
SD = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(SD)

R, N, WOUT = 64, 2, 12
Bucle, tension_esperada = SD.Bucle, SD.tension_esperada


def salida(bits):
    return SD.salida(bits, R, N, WOUT)


def tension(y):
    return SD.tension(y, R, N, WOUT)
