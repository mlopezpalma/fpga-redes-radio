"""Banco del ejercicio 23.9: la FFT de 64 puntos con tres productos, bit a bit con el modelo de 28a."""
import cocotb

import modelo
from comun_fft import ejecuta, tono, tramas_aleatorias

N = 64


@cocotb.test()
async def aleatoria(dut):
    """Doce tramas aleatorias (semilla 239) con un 25 % de huecos."""
    await ejecuta(dut, tramas_aleatorias(N, 12, 239), N, huecos=0.25, semilla=239)


@cocotb.test()
async def extremos(dut):
    """Componentes en todo el rango (saturación) y un tono: la latencia no cambia."""
    lat = await ejecuta(dut, tramas_aleatorias(N, 4, 2390, circulo=False) + [tono(N, 7, 32000)], N)
    assert lat == modelo.latencia(N)
