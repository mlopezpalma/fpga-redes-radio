"""Banco del ejercicio 21.10: el Hilbert antisimétrico contra el modelo, bit a bit, y contra la física."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_val.value, dut.x.value, dut.rst.value = 0, 0, 1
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


async def flujo(dut, xs, rng, hueco=0.0):
    ys = []
    mon = cocotb.start_soon(recoge(dut, len(xs), ys))
    i = 0
    while i < len(xs):
        manda = rng.random() >= hueco
        dut.x_val.value = int(manda)
        dut.x.value = (xs[i] if manda else 0) & 0xFFFF
        i += manda
        await FallingEdge(dut.clk)
    dut.x_val.value = 0
    await mon
    assert ys == modelo.fir(xs), "salida distinta del modelo"
    return ys


@cocotb.test()
async def impulso(dut):
    await arranca(dut)
    await flujo(dut, [32767] + [0] * 40, random.Random(0))


@cocotb.test()
async def cuadratura(dut):
    """cos(2π·0,2·n) sale como sen(2π·0,2·(n − 15)): desfase de 90° tras el retardo de grupo (N − 1)/2."""
    await arranca(dut)
    f, a = 0.2, 20000
    xs = [round(a * math.cos(2 * math.pi * f * n)) for n in range(300)]
    ys = await flujo(dut, xs, random.Random(1))
    err = max(abs(ys[n] - a * math.sin(2 * math.pi * f * (n - 15))) for n in range(60, 300))
    assert err < 0.01 * a, f"error {err}"


@cocotb.test()
async def aleatoria(dut):
    """2000 muestras al azar (semilla 2110) con un 25 % de huecos."""
    await arranca(dut)
    rng = random.Random(2110)
    await flujo(dut, [rng.randrange(-32768, 32768) for _ in range(2000)], rng, hueco=0.25)
