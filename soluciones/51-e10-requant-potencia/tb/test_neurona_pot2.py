"""Banco del ejercicio 46.10: bit a bit contra el modelo, con extremos y al azar."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def arranca(dut, desp):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value = dut.primero.value = dut.ultimo.value = 0
    dut.x.value = dut.w.value = dut.sesgo.value = 0
    dut.desp.value, dut.rst.value = desp, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, sal, ciclos):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            sal.append(int(dut.y.value))


async def compara(dut, neuronas, desp, rng=None):
    sal = []
    n = sum(len(x) for x, _, _ in neuronas)
    mon = cocotb.start_soon(recoge(dut, sal, 3 * n + 20))
    for xs, ws, b in neuronas:
        for k, (x, w) in enumerate(zip(xs, ws)):
            while rng is not None and rng.random() < 0.2:
                dut.val.value = 0
                await RisingEdge(dut.clk)
            dut.val.value, dut.primero.value = 1, int(k == 0)
            dut.ultimo.value = int(k == len(xs) - 1)
            dut.x.value, dut.w.value, dut.sesgo.value = x, w, b
            await RisingEdge(dut.clk)
    dut.val.value = 0
    await mon
    assert sal == [modelo.neurona(xs, ws, b, desp) for xs, ws, b in neuronas]
    await RisingEdge(dut.clk)
    return sal


@cocotb.test()
async def dirigida(dut):
    await arranca(dut, 3)               # M = 1/8
    s = await compara(dut, [([10, 20, 30, 40], [1, -2, 3, 4], 6),
                            ([200, 0, 255, 7], [-5, 9, -1, 2], 100),
                            ([255] * 256, [127] * 256, 0)], 3)
    assert s == [28, 0, 255], s


@cocotb.test()
async def aleatoria(dut):
    """Tres capas al azar (semilla 46) con huecos del 20 %."""
    rng = random.Random(46)
    for capa in range(3):
        desp = rng.randrange(6, 14)
        if capa == 0:
            await arranca(dut, desp)
        else:
            dut.desp.value = desp
            await RisingEdge(dut.clk)
        neuronas = []
        for _ in range(12):
            n = rng.randrange(1, 257)
            neuronas.append(([rng.randrange(256) for _ in range(n)],
                             [rng.randrange(-128, 128) for _ in range(n)],
                             rng.randrange(-(1 << 16), 1 << 16)))
        await compara(dut, neuronas, desp, rng)
