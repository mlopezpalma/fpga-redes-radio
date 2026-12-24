"""Banco del ejercicio 46.9: las 4096 entradas bit a bit contra el modelo,
el error frente a la sigmoide real y una prueba aleatoria con huecos."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value, dut.a.value, dut.rst.value = 0, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, sal, ciclos):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            sal.append(int(dut.y.value))


async def pasa(dut, entradas, rng=None):
    sal = []
    mon = cocotb.start_soon(recoge(dut, sal, 3 * len(entradas) + 10))
    for a in entradas:
        while rng is not None and rng.random() < 0.3:
            dut.val.value = 0
            await RisingEdge(dut.clk)
        dut.val.value, dut.a.value = 1, a
        await RisingEdge(dut.clk)
    dut.val.value = 0
    await mon
    assert sal == [modelo.sigmoide(a) for a in entradas]
    await RisingEdge(dut.clk)
    return sal


@cocotb.test()
async def todas(dut):
    """Las 4096 entradas; error máximo ≤ h²/(48√3) + 1/512 + 2^-16 con h = 1."""
    await arranca(dut)
    ents = list(range(-2048, 2048))
    sal = await pasa(dut, ents)
    err = max(abs(y / 256 - 1 / (1 + math.exp(-a / 256))) for a, y in zip(ents, sal))
    assert err <= 1 / (48 * math.sqrt(3)) + 1 / 512 + 2 ** -16, err


@cocotb.test()
async def aleatoria(dut):
    """1000 entradas al azar (semilla 46) con un 30 % de ciclos sin dato."""
    rng = random.Random(46)
    await arranca(dut)
    await pasa(dut, [rng.randrange(-2048, 2048) for _ in range(1000)], rng)
