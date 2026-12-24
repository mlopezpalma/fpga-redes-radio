"""Banco del popcount segmentado: cada salida contra el modelo, 2 ciclos después."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def compara(dut, xs):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    sal = []
    for x in xs + [0] * modelo.LATENCIA:
        await FallingEdge(dut.clk)
        dut.x.value = x
        await RisingEdge(dut.clk)
        await ReadOnly()
        v = dut.c.value
        sal.append(int(v) if v.is_resolvable else None)   # al principio, X
    # tras el flanco k, c vale popcount(xs[k − 1]): la segunda etapa va un ciclo detrás
    ref = [modelo.popcount(x) for x in xs]
    assert sal[modelo.LATENCIA - 1:modelo.LATENCIA - 1 + len(xs)] == ref


@cocotb.test()
async def extremos(dut):
    n = modelo.N
    await compara(dut, [0, (1 << n) - 1, 1, 1 << (n - 1), int("01" * (n // 2), 2)])


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(50)
    await compara(dut, [rng.getrandbits(modelo.N) for _ in range(2000)])
