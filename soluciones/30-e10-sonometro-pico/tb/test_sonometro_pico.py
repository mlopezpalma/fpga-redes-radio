"""Banco del ejercicio 10: nivel y pico de cada ventana, bit a bit con el modelo, y el factor de cresta."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def corre(dut, xs, huecos=0.0, rng=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.x_val.value = 0
    dut.x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    sal, k = [], 0
    while len(sal) < len(xs) >> modelo.K:
        if k < len(xs) and not (rng and rng.random() < huecos):
            dut.x.value, dut.x_val.value = xs[k], 1
            k += 1
        else:
            dut.x_val.value = 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.nivel_val.value):
            sal.append((dut.nivel.value.to_signed(), dut.pico.value.to_signed()))
        await FallingEdge(dut.clk)
    return sal


def seno(n, periodo, a):
    return [round(a * math.sin(2 * math.pi * k / periodo)) for k in range(n)]


@cocotb.test()
async def cresta(dut):
    """Seno a 0 y −20 dBFS: los dos niveles cuadran con el modelo y el pico queda 3,01 dB por encima."""
    n = 1 << modelo.K
    xs = seno(n, 64, 32767) + seno(n, 64, 3277) + [0] * n
    sal = await corre(dut, xs)
    assert sal == modelo.niveles(xs), f"{sal} frente a {modelo.niveles(xs)}"
    for niv, pic in sal[:2]:
        assert abs((pic - niv) / 16 - 10 * math.log10(2)) < 0.1


@cocotb.test()
async def aleatoria(dut):
    """Seis ventanas de ruido de amplitud al azar (semilla 25), con un 30 % de huecos."""
    rng = random.Random(25)
    xs = []
    for _ in range(6):
        a = int(32767 * 10 ** (-rng.uniform(0, 70) / 20))
        xs += [rng.randint(-a, a) for _ in range(1 << modelo.K)]
    sal = await corre(dut, xs, 0.3, random.Random(26))
    assert sal == modelo.niveles(xs)
