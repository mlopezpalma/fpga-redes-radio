"""Banco de la FFT inversa de 64 puntos (envoltorio ifft64): bit a bit con modelo.py y vuelta atrás."""
import cocotb
import numpy as np

import modelo
from comun_fft import ejecuta, tramas_aleatorias

N = 64


@cocotb.test()
async def aleatoria(dut):
    """Diez tramas aleatorias (semilla 640) con un 10 % de huecos."""
    await ejecuta(dut, tramas_aleatorias(N, 10, 640), N, huecos=0.1, semilla=640, inversa=True)


@cocotb.test()
async def ida_y_vuelta(dut):
    """IFFT(FFT(x)) del modelo vuelve a x/N a menos de 2 LSB; el hardware da lo mismo que el modelo."""
    x = tramas_aleatorias(N, 4, 641)
    espectros = [modelo.fft(xr, xi, N=N) for xr, xi in x]
    for (xr, xi), (Xr, Xi) in zip(x, espectros):
        yr, yi = modelo.fft(Xr, Xi, N=N, inversa=True)
        assert np.max(np.abs(yr + 1j * yi - (xr + 1j * xi) / N)) < 2
    await ejecuta(dut, espectros, N, inversa=True)
