"""Banco del CIC interpolador (ejercicio 24.10): R salidas por entrada, bit a bit con el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_val.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, n, ys):
    while len(ys) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())


async def flujo(dut, xs, rng, hueco_max=0):
    ys = []
    mon = cocotb.start_soon(recoge(dut, len(xs) * modelo.R, ys))
    for x in xs:
        dut.x_val.value = 1
        dut.x.value = x & ((1 << modelo.WIN) - 1)
        await FallingEdge(dut.clk)
        dut.x_val.value = 0
        for _ in range(modelo.R - 1 + rng.randrange(hueco_max + 1)):
            await FallingEdge(dut.clk)
    await mon
    await FallingEdge(dut.clk)
    return ys


def compara(ys, xs):
    ref = modelo.cic_int(xs)
    assert len(ys) == len(ref), f"salen {len(ys)} de {len(ref)}"
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}: {ys[malas[0]]} ≠ {ref[malas[0]]}"


@cocotb.test()
async def continua(dut):
    """Ganancia 1: una continua de fondo de escala sale igual tras el transitorio."""
    await arranca(dut)
    xs = [32767] * 12 + [-32768] * 12
    ys = await flujo(dut, xs, random.Random(1))
    compara(ys, xs)
    assert ys[-1] == -32768 and ys[12 * modelo.R - 1] == 32767


@cocotb.test()
async def aleatoria(dut):
    """600 entradas al azar (semilla 24), unas seguidas y otras con huecos de hasta 5 ciclos."""
    await arranca(dut)
    rng = random.Random(24)
    xs = [rng.randrange(-32768, 32768) for _ in range(600)]
    ys = await flujo(dut, xs, rng, hueco_max=5)
    compara(ys, xs)
