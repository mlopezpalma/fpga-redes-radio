"""Figura del sistema S4 del capítulo 36: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/36_sistema.py → png/36-sistema.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S4", "36", [["ent", "c8b"], ["enl", "ali"], ["paq", "dma"]])


FIG = {"sistema": sistema}

if __name__ == "__main__":
    print(sistema())
