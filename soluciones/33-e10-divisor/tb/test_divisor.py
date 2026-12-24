"""Banco del divisor: cocientes bit a bit con modelo.divide(), dirigidos y 500 aleatorios (semilla 28)."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

WX, WN = 24, 15


async def divide(dut, x, n):
    dut.x.value, dut.n.value, dut.inicio.value = x, n, 1
    await RisingEdge(dut.clk)
    dut.inicio.value = 0
    for ciclos in range(1, WX + 3):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.listo.value == 1:
            q = dut.q.value.to_unsigned()
            await RisingEdge(dut.clk)
            return q, ciclos
    raise AssertionError("listo no sube")


@cocotb.test()
async def cocientes(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.inicio.value = 0
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(28)
    casos = [(0, 1), (1, 1), (2**WX - 1, 1), (2**WX - 1, 2**WN - 1), (12345, 0), (159 * 80, 80)]
    casos += [(rng.randrange(2**WX), rng.randrange(1, 2**WN)) for _ in range(500)]
    for x, n in casos:
        q, ciclos = await divide(dut, x, n)
        assert q == modelo.divide(x, n, WX), f"{x}/{n}: {q}"
        assert ciclos == WX, f"latencia {ciclos}"
