"""Banco cocotb de 25b-adc-paralelo (W = 12, K = 4, DIV = 2): bit a bit contra modelo.py."""
import random

import cocotb
import numpy as np

import modelo
from comun import Traza, prueba

W, K, DIV = 12, 4, 2


@cocotb.test()
async def extremos(dut):
    """Fondo de escala, cero, medio y recortes por arriba y por abajo."""
    pal = [0, 4095, 2048, 2047, 1, 4094] * 8 + [4095] * 8 + [0] * 8
    otr = [0] * 48 + [1] * 16
    await prueba(dut, pal, otr, W, K, DIV)


@cocotb.test()
async def seno(dut):
    """Seno a 0,95 del fondo de escala cuantificado con el ADC ideal del modelo."""
    n = np.arange(1024)
    pal, otr = modelo.cuantifica(0.95 * np.sin(2 * np.pi * 7 * n / 1024), W)
    await prueba(dut, list(pal), list(otr), W, K, DIV)


@cocotb.test()
async def aleatoria(dut):
    """2000 palabras al azar con un 5 % de OTR (semilla 20)."""
    rng = random.Random(20)
    pal = [rng.randrange(1 << W) for _ in range(2000)]
    otr = [int(rng.random() < 0.05) for _ in range(2000)]
    await prueba(dut, pal, otr, W, K, DIV)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos."""
    t = Traza(dut, ["adc_clk", "d_adc", "val", "muestra:s", "val_suma", "suma:s"], "25b-adc-paralelo-arranque")
    cap = cocotb.start_soon(t.captura(48))
    pal = [0x800 + k for k in range(16)] + [0x800] * 8
    await prueba(dut, pal, [0] * len(pal), W, K, DIV)
    await cap
    t.guarda()
