"""Banco de la solución 10: producto bit a bit y latencia de W/2 ciclos."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def multiplica(dut, a, b):
    dut.a.value, dut.b.value, dut.inicio.value = a, b, 1
    await RisingEdge(dut.clk)
    dut.inicio.value = 0
    for ciclo in range(1, 3 * modelo.W):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.listo.value == 1:
            assert ciclo == modelo.CICLOS, f"latencia {ciclo}"
            p = dut.p.value.to_signed()
            assert p == modelo.producto(a, b), f"{a}·{b}: {p}"
            await RisingEdge(dut.clk)
            return
    raise AssertionError("no llega listo")


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.inicio.value = 1, 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


@cocotb.test()
async def esquinas(dut):
    await arranca(dut)
    m = 1 << (modelo.W - 1)
    for a, b in [(-m, -m), (-m, m - 1), (m - 1, m - 1), (0, -m), (1, -1), (-1, -1), (12345, -57)]:
        await multiplica(dut, a, b)


@cocotb.test()
async def aleatoria(dut):
    """500 productos al azar con semilla 4."""
    await arranca(dut)
    rng = random.Random(4)
    m = 1 << (modelo.W - 1)
    for _ in range(500):
        await multiplica(dut, rng.randrange(-m, m), rng.randrange(-m, m))
