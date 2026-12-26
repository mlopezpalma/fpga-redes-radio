"""Figura del sistema S2 del capítulo 31: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/31_sistema.py → png/31-sistema.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S2", "31", [["mic", "fir"], ["eco", "son"], ["paq", "dma"]])


FIG = {"sistema": sistema}

if __name__ == "__main__":
    print(sistema())
