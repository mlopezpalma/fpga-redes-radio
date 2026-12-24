"""Banco del mezclador complejo: bit a bit contra modelo.py y la física de la imagen."""
import math
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo


async def corre(dut, xi, xq, fcw, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.xi.value = dut.xq.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    out = []
    for k in range(len(xi) + modelo.LATENCIA):
        dut.xi.value = xi[k] if k < len(xi) else 0
        dut.xq.value = xq[k] if k < len(xq) else 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k + 1 >= modelo.LATENCIA:
            out.append((dut.yi.value.to_signed(), dut.yq.value.to_signed()))
        await Timer(1, unit="ns")
    yi, yq = modelo.mezcla(xi, xq, fcw)
    errores = sum(o != r for o, r in zip(out, zip(yi, yq)))
    assert errores == 0, f"{errores} muestras distintas del modelo"
    return np.array([a + 1j * b for a, b in out[:len(xi)]])


@cocotb.test()
async def tono_complejo(dut):
    """e^(j2π(f0+1/64)n) baja a +1/64 de fs: ninguna raya en −1/64."""
    n, a = 1024, 1500
    f = 1 / 16 + 1 / 64
    xi = [round(a * math.cos(2 * math.pi * f * k)) for k in range(n)]
    xq = [round(a * math.sin(2 * math.pi * f * k)) for k in range(n)]
    y = await corre(dut, xi, xq, 0x1000_0000)
    Y = np.abs(np.fft.fft(y))
    assert 20 * np.log10(Y[n // 64] / Y[-n // 64]) > 40


@cocotb.test()
async def extremos(dut):
    """xi = xq = −2048: |y| llega a 2048·√2 = 2896, que cabe en W + 1 bits."""
    await corre(dut, [-2048] * 200, [-2048] * 200, 0x0200_0000)


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(37)
    for k in range(5):
        xi = [rng.randrange(-2048, 2048) for _ in range(300)]
        xq = [rng.randrange(-2048, 2048) for _ in range(300)]
        await corre(dut, xi, xq, rng.randrange(1 << 32), reloj=(k == 0))
