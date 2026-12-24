"""Banco del ejercicio 9.9: modelo, protocolo P1-P3 y la inanición que rompe P4."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

N = 4


async def flanco(dut, ref, req, rst=0):
    await FallingEdge(dut.clk)
    dut.req.value, dut.rst.value = req, rst
    await RisingEdge(dut.clk)
    await ReadOnly()
    gnt = int(dut.gnt.value)
    assert gnt == ref.paso(req, rst)
    if not rst:
        assert gnt & (gnt - 1) == 0 and gnt & ~req == 0 and (gnt != 0) == (req != 0)
    return gnt


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    ref = modelo.Prioridad(N)
    await flanco(dut, ref, 0, 1)
    return ref


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(9)
    ref = await arranca(dut)
    for _ in range(3000):
        await flanco(dut, ref, rng.getrandbits(N))


@cocotb.test()
async def inanicion(dut):
    """Con 0 y 1 pidiendo siempre, 1 no es servido nunca: la espera crece sin cota."""
    ref = await arranca(dut)
    espera = 0
    for _ in range(50):
        g = await flanco(dut, ref, 0b0011)
        espera = 0 if g & 0b0010 else espera + 1
    assert espera == 50
