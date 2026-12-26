"""Figura del sistema S1 del capítulo 33: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/33_sistema.py → png/33-sistema.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S1", "33", [["cam", "cdc"], ["med", "sob"], ["cen", "paq"]])


FIG = {"sistema": sistema}

if __name__ == "__main__":
    print(sistema())
