"""Banco del ejercicio 9.10: el árbitro de 09a con N = 5, que no es potencia de dos."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def flanco(dut, ref, espera, req, rst=0):
    n = len(dut.req)
    await FallingEdge(dut.clk)
    dut.req.value, dut.rst.value = req, rst
    await RisingEdge(dut.clk)
    await ReadOnly()
    gnt = int(dut.gnt.value)
    assert gnt == ref.paso(req, rst), f"req={req:0{n}b} gnt={gnt:0{n}b}"
    if not rst:
        assert gnt & (gnt - 1) == 0 and gnt & ~req == 0 and (gnt != 0) == (req != 0)
        for i in range(n):
            espera[i] = 0 if (gnt >> i) & 1 or not (req >> i) & 1 else espera[i] + 1
            assert espera[i] <= n - 1
    return gnt


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    n = len(dut.req)
    ref, espera = modelo.Arbitro(n), [0] * n
    await flanco(dut, ref, espera, 0, 1)
    return n, ref, espera


@cocotb.test()
async def turno(dut):
    n, ref, espera = await arranca(dut)
    vistos = [await flanco(dut, ref, espera, (1 << n) - 1) for _ in range(2 * n)]
    assert vistos == [1 << i for i in range(n)] * 2


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(10)
    n, ref, espera = await arranca(dut)
    for _ in range(4000):
        await flanco(dut, ref, espera, sum((rng.random() < 0.8) << i for i in range(n)))
