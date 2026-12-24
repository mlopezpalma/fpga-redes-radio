"""Banco de 17-e8: cada ciclo contra modelo.py, con k fijo y con k aleatorio por muestra."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

W = modelo.W
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.x_val.value, dut.x.value, dut.k.value = 1, 0, 0, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas):
    ref = modelo.media_exp_k(entradas)
    malas = []
    for i, (val, x, k) in enumerate(entradas):
        dut.x_val.value, dut.x.value, dut.k.value = val, x & ((1 << W) - 1), k
        await RisingEdge(dut.clk)
        await ReadOnly()
        y, v = ref[i]
        if int(dut.y_val.value) != v or (v and dut.y.value.to_signed() != y):
            malas.append(i)
        await Timer(1, unit="ns")
    assert not malas, f"{len(malas)} ciclos distintos; el primero, el {malas[0]}"


@cocotb.test()
async def cada_k(dut):
    """Un escalón de +20 000 y otro de −20 000 con cada k de 0 a 7."""
    await arranca(dut)
    await ejecuta(dut, [e for k in range(8) for e in [(1, 20000, k)] * 60 + [(1, -20000, k)] * 60])


@cocotb.test()
async def aleatoria(dut):
    """4000 ciclos con x, k y validez aleatorios (semilla fija)."""
    await arranca(dut)
    rng = random.Random(1708)
    await ejecuta(dut, [(int(rng.random() < 0.8), rng.randint(MIN, MAX), rng.randrange(8)) for _ in range(4000)])
