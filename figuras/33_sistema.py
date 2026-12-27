"""Figuras de los sistemas S1 y S6 del capítulo 33: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/33_sistema.py [sistema sistema_s6] → png/33-sistema.png y png/33-sistema-s6.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S1", "33", [["cam", "cdc"], ["med", "sob"], ["cen", "paq"]])


def sistema_s6():
    return sistemas_fig.dibuja("S6", "33", [["cam", "cdc"], ["ecu", "gau"], ["ero", "dil"], ["cen", "paq"]],
                               sufijo="-s6")


FIG = {"sistema": sistema, "sistema_s6": sistema_s6}

if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        print(FIG[nombre]())
