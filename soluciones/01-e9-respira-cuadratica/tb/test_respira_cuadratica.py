"""Banco del ejercicio 1.9 (N = 12, W = 4 en la simulación): bit a bit contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo


async def reset(dut, n=3):
    dut.rst.value = 1
    for _ in range(n):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, n):
    ref = modelo.salidas(n)
    err = 0
    for k in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        err += int(dut.led_respira.value) != ref[k]
    await RisingEdge(dut.clk)
    return err


@cocotb.test()
async def dos_vueltas(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await reset(dut)
    assert await compara(dut, 2 << 12) == 0


@cocotb.test()
async def aleatoria(dut):
    """Resets en instantes al azar con semilla 9."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(9)
    for _ in range(6):
        await reset(dut, rng.randrange(1, 5))
        assert await compara(dut, rng.randrange(1, 6000)) == 0
