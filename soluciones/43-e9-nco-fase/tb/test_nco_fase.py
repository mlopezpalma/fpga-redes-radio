"""Banco del ejercicio 38.9: bit a bit contra el modelo, y un desfase de π/2."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def captura(dut, fcw, desfase, n, reloj):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value, dut.desfase.value, dut.rst.value = fcw, desfase, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    for _ in range(modelo.LATENCIA - 1):
        await RisingEdge(dut.clk)
    s, c = [], []
    for _ in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        s.append(dut.seno.value.to_signed())
        c.append(dut.coseno.value.to_signed())
    await RisingEdge(dut.clk)
    return np.array(s), np.array(c)


@cocotb.test()
async def desfases(dut):
    rng = random.Random(38)
    casos = [(0x0123_4567, 0), (0x0123_4567, 1024), (0x3F00_0001, 2047)]
    casos += [(rng.randrange(1 << 32), rng.randrange(4096)) for _ in range(5)]
    for k, (fcw, d) in enumerate(casos):
        s, c = await captura(dut, fcw, d, 800, reloj=(k == 0))
        s_ref, c_ref = modelo.nco(fcw, d, 800)
        assert np.array_equal(s, s_ref) and np.array_equal(c, c_ref), (fcw, d)


@cocotb.test()
async def cuarto_de_vuelta(dut):
    """Con desfase 2^(P-2) = π/2, el seno es el coseno sin desfase."""
    s90, _ = await captura(dut, 0x0123_4567, 1024, 500, reloj=True)
    _, c0 = await captura(dut, 0x0123_4567, 0, 500, reloj=False)
    assert np.array_equal(s90, c0)
