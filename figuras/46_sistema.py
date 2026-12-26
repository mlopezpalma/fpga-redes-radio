"""Figura del sistema S3 del capítulo 46: su diseño de bloques real de la KV260 (figuras/sistemas_fig.py).
Uso: python figuras/46_sistema.py → png/46-sistema.png"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sistemas_fig  # noqa: E402


def sistema():
    return sistemas_fig.dibuja("S3", "46", [["modq", "demq"], ["paq", "dma"], ["smc_hp", "ps"]])


FIG = {"sistema": sistema}

if __name__ == "__main__":
    print(sistema())
