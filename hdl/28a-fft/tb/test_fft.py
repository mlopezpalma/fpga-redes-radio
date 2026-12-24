"""Banco de la FFT de 256 puntos: compara cada bin con modelo.py, bit a bit."""
import sys
from pathlib import Path

import cocotb
import numpy as np

import modelo
from comun_fft import ejecuta, tono, tramas_aleatorias

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N = 256


@cocotb.test()
async def impulso(dut):
    """Un impulso de 25 600 da 100 en todos los bins: 25 600/256."""
    xr = np.zeros(N, dtype=np.int64)
    xr[0] = 25600
    await ejecuta(dut, [(xr, np.zeros(N, dtype=np.int64))], N)


@cocotb.test()
async def tonos(dut):
    """Tonos complejos en los bins 5 y 200 (este, frecuencia negativa)."""
    await ejecuta(dut, [tono(N, 5, 30000), tono(N, 200, 12000)], N)


@cocotb.test()
async def aleatoria(dut):
    """Seis tramas aleatorias con |x| ≤ 32 767 (semilla 23) y un 20 % de ciclos sin muestra."""
    await ejecuta(dut, tramas_aleatorias(N, 6, 23), N, huecos=0.2, semilla=23)


@cocotb.test()
async def saturacion(dut):
    """Componentes en todo el rango de 16 bits: |x| llega a 46 341 y la saturación trabaja."""
    await ejecuta(dut, tramas_aleatorias(N, 3, 230, circulo=False), N)


@cocotb.test()
async def latencia(dut):
    """La primera salida válida llega tras modelo.latencia(N) muestras."""
    lat = await ejecuta(dut, tramas_aleatorias(N, 2, 231), N)
    assert lat == modelo.latencia(N), f"latencia {lat}, el modelo dice {modelo.latencia(N)}"
