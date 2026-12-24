"""Modelo del aleatorizador de ocho bits por ciclo del ejercicio 32.10: ocho pasos del de 37c por palabra,
el bit 0 primero. Así se comprueba contra el modelo de un bit."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_37c", Path(__file__).resolve().parents[2] / "hdl" / "37c-aleatorizador" / "modelo.py")
A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(A)


def a_bits(palabras):
    return [(p >> i) & 1 for p in palabras for i in range(8)]


def a_palabras(bits):
    return [sum(b << i for i, b in enumerate(bits[k:k + 8])) for k in range(0, len(bits), 8)]


def procesa(palabras, semilla=0x7F, autosinc=0, deshacer=0):
    return a_palabras(A.procesa(a_bits(palabras), semilla, autosinc, deshacer))
