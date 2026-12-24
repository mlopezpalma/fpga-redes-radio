"""Solución del ejercicio 48.9: la red de 53a con P = 4 MAC por ciclo.

Es la misma red (los mismos enteros) que hdl/53a-mlp-mnist; solo cambia el empaquetado de los
pesos: 4 neuronas por palabra de 32 bits. `python modelo.py` escribe rtl/*.hex desde la red de 53a.
"""
import importlib.util
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
BASE = AQUI.parents[1] / "hdl" / "53a-mlp-mnist"
P = 4
LATENCIA_FIJA = 4 + 4 + 10           # vaciado de las dos capas y argmax


def _base():
    spec = importlib.util.spec_from_file_location("modelo_53a_base", BASE / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


BASE_M = _base()
sys.path.insert(0, str(BASE))
import mnist  # noqa: E402,F401  (el banco lo usa)


def inferencia(X):
    return BASE_M.inferencia(X, AQUI / "rtl", P)


def ciclos(p=P):
    """Ciclos desde la última palabra de la imagen hasta val_sal (ecuación de los ciclos sin la carga)."""
    n0, n1, n2 = BASE_M.N0, BASE_M.N1, BASE_M.N2
    return -(-n1 // p) * n0 + -(-n2 // p) * n1 + LATENCIA_FIJA


palabras_imagen = BASE_M.palabras_imagen

if __name__ == "__main__":
    BASE_M.escribe(*BASE_M.cargar_pesos(), rtl=AQUI / "rtl", p=P)
