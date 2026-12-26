"""Figura del sistema S5 del capítulo 34: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/34_sistema.py → png/34-sistema.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S5", "34", [["dma", "uart", "crc"]])


FIG = {"sistema": sistema}

if __name__ == "__main__":
    print(sistema())
