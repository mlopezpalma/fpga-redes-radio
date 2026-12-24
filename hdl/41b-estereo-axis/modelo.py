"""Modelo de 41b-estereo-axis: la salida AXI-Stream es la de 41a empaquetada, con tlast al final de cada imagen.

    tdata = sad · 16 + disp (12 + 4 bits), una palabra por par de píxeles de entrada;
    tlast = 1 en la última palabra de cada imagen de ANCHO × ALTO.
Los registros: ID = 0x36B00100, GEOMETRIA = ALTO · 2^16 + ANCHO, DISPARIDADES = D.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_41a", Path(__file__).resolve().parents[1] / "41a-estereo-sad" / "modelo.py")
sad = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sad)

ID = 0x36B00100
ANCHO, ALTO, D = 160, 120, 16
LAT = sad.latencia(D) + 1     # 41a más el registro de la FIFO de salida


def palabras(izq, der):
    """Lo que sale por m_axis para una imagen: lista de (tdata, tlast)."""
    out = sad.estereo(izq, der, D)
    n = len(out)
    return [((s << 4) | d, int(k == n - 1)) for k, (_, d, s) in enumerate(out)]


def entrada(izq, der):
    """tdata de s_axis para una imagen: der · 256 + izq, en orden de barrido."""
    return [int(r) << 8 | int(l) for fl, fr in zip(izq, der) for l, r in zip(fl, fr)]
