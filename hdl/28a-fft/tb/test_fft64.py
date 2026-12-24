"""Banco de la FFT de 64 puntos (envoltorio fft64): la de OFDM. Bit a bit con modelo.py."""
import sys
from pathlib import Path

import cocotb

import modelo
from comun_fft import ejecuta, tono, tramas_aleatorias

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N = 64


@cocotb.test()
async def aleatoria(dut):
    """Veinte tramas aleatorias (semilla 64) con un 30 % de huecos en ent_val."""
    await ejecuta(dut, tramas_aleatorias(N, 20, 64), N, huecos=0.3, semilla=64)


@cocotb.test()
async def continua(dut):
    """Tramas seguidas sin huecos y latencia exacta."""
    lat = await ejecuta(dut, tramas_aleatorias(N, 8, 65), N)
    assert lat == modelo.latencia(N), f"latencia {lat}, el modelo dice {modelo.latencia(N)}"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: un tono en el bin 3 y la salida de la primera trama."""
    t = Traza(dut, ["ent_val", "ent_re:s", "sal_val", "sal_ini", "sal_k", "sal_re:s"], "28a-fft-arranque")
    await ejecuta(dut, [tono(N, 3, 20000), tono(N, 3, 20000)], N, traza=t, ciclos_traza=230)
    t.guarda()
