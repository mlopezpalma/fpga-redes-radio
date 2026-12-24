"""Modelo de 49b-rx-axis: 49a (modelo ciclo a ciclo) seguido de dos CIC de 29a y el empaquetado {Q, I}.

Devuelve la secuencia de palabras de 32 bits que salen hacia el DMA si nunca hay contrapresión; con
contrapresión, las que salen son una subsecuencia de estas y las que faltan se cuentan en «desborde».
"""
import importlib.util
from pathlib import Path

AQUI = Path(__file__).resolve().parent
R, N, PAQ = 8, 4, 256


def _carga(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


LVDS = _carga("modelo_49a", AQUI.parent / "49a-lvds-iq" / "modelo.py")
CIC = _carga("modelo_29a", AQUI.parent / "29a-cic" / "modelo.py")


def palabras(entradas, modo2r=0, r=R, n=N):
    sal = [s for s in LVDS.simula(entradas + [(0, 0, 0, 0)] * LVDS.LATENCIA, modo2r) if s[4]]
    yi = CIC.cic([s[0] for s in sal], r=r, n=n, m=1, win=12, wout=16)
    yq = CIC.cic([s[1] for s in sal], r=r, n=n, m=1, win=12, wout=16)
    return [((q & 0xFFFF) << 16) | (i & 0xFFFF) for i, q in zip(yi, yq)]
