"""Banco de 17-e9: cada ciclo contra modelo.py; la carga hace que y salte al valor de x sin transitorio."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

W = modelo.W
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.x_val.value, dut.x.value, dut.carga.value = 1, 0, 0, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas):
    ref = modelo.media_exp_carga(entradas)
    malas, ys = [], []
    for i, (val, x, c) in enumerate(entradas):
        dut.x_val.value, dut.x.value, dut.carga.value = val, x & ((1 << W) - 1), c
        await RisingEdge(dut.clk)
        await ReadOnly()
        y, v = ref[i]
        if v:
            ys.append(dut.y.value.to_signed())
        if int(dut.y_val.value) != v or (v and dut.y.value.to_signed() != y):
            malas.append(i)
        await Timer(1, unit="ns")
    assert not malas, f"{len(malas)} ciclos distintos; el primero, el {malas[0]}"
    return ys


@cocotb.test()
async def carga_inicial(dut):
    """Con carga en la primera muestra, y vale 5000 desde la primera salida: sin transitorio."""
    await arranca(dut)
    ys = await ejecuta(dut, [(1, 5000, 1)] + [(1, 5000, 0)] * 20)
    assert ys[0] == 5000 and all(y == 5000 for y in ys)


@cocotb.test()
async def aleatoria(dut):
    """4000 ciclos aleatorios con carga al 2 % (semilla fija)."""
    await arranca(dut)
    rng = random.Random(1709)
    await ejecuta(dut, [(int(rng.random() < 0.8), rng.randint(MIN, MAX), int(rng.random() < 0.02))
                        for _ in range(4000)])
