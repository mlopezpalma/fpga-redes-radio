"""Banco del ejercicio 1.10 (M = 5 en la simulación): bit a bit contra el modelo y periodo exacto."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

M = 5


async def reset(dut, n=3):
    dut.rst.value = 1
    for _ in range(n):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


@cocotb.test()
async def periodo(dut):
    """El LED cambia exactamente cada M ciclos: periodo 2·M."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await reset(dut)
    ref = modelo.salidas(200, M)
    for k in range(200):
        await RisingEdge(dut.clk)
        await ReadOnly()
        assert int(dut.led.value) == ref[k], f"ciclo {k}"
    await RisingEdge(dut.clk)


@cocotb.test()
async def aleatoria(dut):
    """Resets en instantes al azar con semilla 10."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(10)
    for _ in range(6):
        await reset(dut, rng.randrange(1, 5))
        n = rng.randrange(1, 100)
        ref = modelo.salidas(n, M)
        for k in range(n):
            await RisingEdge(dut.clk)
            await ReadOnly()
            assert int(dut.led.value) == ref[k]
        await RisingEdge(dut.clk)
