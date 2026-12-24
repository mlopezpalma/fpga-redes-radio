"""Banco de 39-e9-tiempo-muerto: bit a bit contra modelo.py y nunca los dos."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def corre(dut, entrada):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.pwm.value = 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    salida = []
    for x in entrada:
        dut.pwm.value = x
        await RisingEdge(dut.clk)
        await ReadOnly()
        salida.append((int(dut.alto.value), int(dut.bajo.value)))
        await FallingEdge(dut.clk)
    return salida


def pwm(c, m=256, periodos=4):
    """PWM centrado como el de 39b con portadora de m pasos."""
    tri = list(range(m)) + list(range(m - 1, -1, -1))
    return [int(p < c) for p in tri] * periodos


@cocotb.test()
async def pwm_centrado(dut):
    """Ciclos de trabajo de 0 a 100 %: D ciclos muertos en cada flanco."""
    entrada = sum((pwm(c, periodos=1) for c in (0, 10, 30, 250, 256)), [])
    entrada += pwm(128, periodos=3)
    salida = await corre(dut, entrada)
    assert salida == modelo.tiempo_muerto(entrada)
    assert all(not (a and b) for a, b in salida)
    # en régimen, con c = 128, el alto conduce 2c − D ciclos por periodo
    trozo = salida[-512:]
    assert sum(a for a, _ in trozo) == 2 * 128 - modelo.D


@cocotb.test()
async def aleatoria(dut):
    """Entrada al azar con pulsos cortos y largos (semilla 34)."""
    rng = random.Random(34)
    entrada, x = [], 0
    while len(entrada) < 5000:
        x ^= 1
        entrada += [x] * rng.choice([1, 2, 5, 49, 50, 51, 80, 300])
    salida = await corre(dut, entrada)
    assert salida == modelo.tiempo_muerto(entrada)
    assert all(not (a and b) for a, b in salida)
