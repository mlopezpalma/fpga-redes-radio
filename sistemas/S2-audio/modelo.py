"""Modelo de S2: el tren PDM de un tono (sigma-delta de 2.º orden de 30b) y la composición de 30b, 26a, 31a y 30c."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

PDM = modelos.carga("30b-pdm")
FIR = modelos.carga("26a-fir")
ECO = modelos.carga("31a-eco")
SON = modelos.carga("30c-sonometro")
R = PDM.R
# el tono: 0,4 de fondo de escala a 1/32 de la frecuencia PCM, en la banda de paso del FIR (hasta 0,1 de fs)
AMPLITUD, F_REL = 0.4, 1 / 32


def pdm(n):
    """n bits del micrófono: el tono por el modulador sigma-delta de 2.º orden."""
    return PDM.sigma_delta2(PDM.tono(n, F_REL / R, AMPLITUD))


def pcm(bits):
    return [int(v) for v in PDM.pcm(bits)]


def eco(bits, d, g):
    return ECO.eco(FIR.fir(pcm(bits)), d, g)


def niveles(bits, d, g, k):
    """Niveles en 1/16 dB (con signo, en 16 bits) que el sonómetro da por cada ventana de 2^k muestras."""
    return [v & 0xFFFF for v in SON.niveles(eco(bits, d, g), k=k)]
