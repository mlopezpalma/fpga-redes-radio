"""Banco de 25-e10-sd-dither: bit a bit contra modelo.py; con x = FS/4 el tono de fs/4 desaparece."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

FS = 1 << 15


async def compara(dut, x):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    y = []
    for xn in x:
        dut.x.value = int(xn)
        y.append(int(dut.y.value))
        await FallingEdge(dut.clk)
    assert y == modelo.sd_dither(x), "bits distintos del modelo"
    return np.array(y)


@cocotb.test()
async def sin_tono(dut):
    """x = FS/4: sin dither el bit se repite cada 8 ciclos y su raya más alta (3fs/8) queda a unos −4 dB;
    con dither de un escalón entero ninguna raya pasa de −20 dB."""
    y = await compara(dut, [FS // 4] * 8192)
    s = np.abs(np.fft.rfft(2 * y - 1.0)) / len(y)
    s[0] = 0
    pico = 20 * np.log10(s.max())
    assert pico < -20, f"raya más alta: {pico:.1f} dB"


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(20)
    await compara(dut, [rng.randint(-FS // 2, FS // 2) for _ in range(5000)])
