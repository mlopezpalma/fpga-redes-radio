"""Banco del modulador IQ: bit a bit contra modelo.py y una prueba de banda lateral única."""
import math
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo


async def corre(dut, i, q, fcw, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.i.value = dut.q.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    out = []
    for k in range(len(i) + modelo.LATENCIA):
        dut.i.value = i[k] if k < len(i) else 0
        dut.q.value = q[k] if k < len(q) else 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k + 1 >= modelo.LATENCIA:
            out.append(dut.y.value.to_signed())
        await Timer(1, unit="ns")
    ref = modelo.modula(i, q, fcw)
    errores = sum(o != r for o, r in zip(out, ref))
    assert errores == 0, f"{errores} muestras distintas del modelo"
    return np.array(out[:len(i)], dtype=float)


@cocotb.test()
async def banda_lateral_unica(dut):
    """i = cos, q = sen de 1/64: la salida es un tono en f0 + 1/64; f0 − 1/64 queda a > 40 dB."""
    n, a = 1024, 1800
    i = [round(a * math.cos(2 * math.pi * k / 64)) for k in range(n)]
    q = [round(a * math.sin(2 * math.pi * k / 64)) for k in range(n)]
    y = await corre(dut, i, q, 0x1000_0000)
    Y = np.abs(np.fft.rfft(y))
    assert 20 * np.log10(Y[n // 16 + n // 64] / Y[n // 16 - n // 64]) > 40


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(37)
    for k in range(5):
        i = [rng.randrange(-2048, 2048) for _ in range(300)]
        q = [rng.randrange(-2048, 2048) for _ in range(300)]
        await corre(dut, i, q, rng.randrange(1 << 32), reloj=(k == 0))
