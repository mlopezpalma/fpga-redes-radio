"""Modelo de S3: la composición de los modelos de 46a (modula) y 46b (demod), y el adaptador paq (quita tuser)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

MOD = modelos.carga("46a-mod-qpsk")
DEM = modelos.carga("46b-demod-qpsk")


def cadena(simbolos):
    """Palabras que deben llegar a la DDR: (zi | zq << 16) de cada símbolo, en el orden en que entran."""
    i, q = MOD.modula(simbolos)
    zi, zq, _ = DEM.demod(i, q)
    return [(int(a) & 0xFFFF) | ((int(b) & 0xFFFF) << 16) for a, b in zip(zi, zq)]


def decisiones(simbolos):
    """Los símbolos decididos: el k es el k − RETARDO enviado (la cascada de los dos RRC)."""
    i, q = MOD.modula(simbolos)
    return [int(x) for x in DEM.demod(i, q)[2]]
