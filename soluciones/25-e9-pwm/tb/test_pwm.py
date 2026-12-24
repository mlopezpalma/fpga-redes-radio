"""Banco de 25-e9-pwm: bit a bit contra modelo.py y densidad media igual a la entrada."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

W = 8


async def compara(dut, x):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    y = []
    for xn in x:
        dut.x.value = int(xn)
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)
        y.append(int(dut.y.value))
    ref = modelo.pwm(x, W)
    assert y == ref, f"{sum(a != b for a, b in zip(y, ref))} bits distintos"
    return y


@cocotb.test()
async def niveles(dut):
    for v in (-128, -64, 0, 37, 127):
        y = await compara(dut, [v] * (1 << W) * 4)
        media = sum(y[1 << W:]) / len(y[1 << W:])
        assert abs(media - (v + 128) / 256) < 1 / 256 + 1e-9, (v, media)


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(20)
    x = []
    for _ in range(12):
        x += [rng.randint(-128, 127)] * rng.randint(50, 600)
    await compara(dut, x)
