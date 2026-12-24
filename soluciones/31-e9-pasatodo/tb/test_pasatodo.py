"""Banco del pasa todo: bit a bit con el modelo y energía conservada (|H| = 1)."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

import modelo


# un solo modelo para todas las pruebas: la BRAM conserva lo escrito entre una prueba y otra
REF = modelo.Pasatodo()


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value, dut.x.value, dut.d.value, dut.g.value, dut.rst.value = 0, 0, 1, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    REF.wp = 0             # el reset borra el puntero, no la memoria
    return REF


async def envia(dut, ref, x, d, g):
    dut.x.value, dut.d.value, dut.g.value, dut.val_ent.value = x, d, g, 1
    await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            break
    y = dut.y.value.to_signed()
    await RisingEdge(dut.clk)
    return y, ref.muestra(x, d, g)


@cocotb.test()
async def impulso(dut):
    """Impulso con d = 37 y g = 0,7: la energía de la salida es la de la entrada (pasa todo)."""
    ref = await arranca(dut)
    ys = []
    for n in range(1500):
        y, r = await envia(dut, ref, 20000 if n == 0 else 0, 37, 22938)
        assert y == r, f"muestra {n}: {y} != {r}"
        ys.append(y)
    e = np.sum(np.array(ys, dtype=float) ** 2) / 20000.0 ** 2
    assert abs(e - 1) < 0.01, e


@cocotb.test()
async def aleatoria(dut):
    """2000 muestras al azar (semilla 26), d y g nuevos cada 250."""
    ref = await arranca(dut)
    rng = random.Random(26)
    for n in range(2000):
        if n % 250 == 0:
            d, g = rng.randrange(1, 4096), rng.randrange(-32768, 32768)
        y, r = await envia(dut, ref, rng.randrange(-16384, 16384), d, g)
        assert y == r, f"muestra {n}: {y} != {r}"
