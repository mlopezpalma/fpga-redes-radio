"""Banco del ejercicio 40.10: bit a bit contra el modelo, y c = A²·sen Δφ."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

W = modelo.W
M = (1 << W) - 1


async def flujo(dut, muestras, huecos=0.0, rng=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.val_ent.value = 1, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    rec = []

    async def recoge():
        while len(rec) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                rec.append(dut.frec.value.to_signed())
    tarea = cocotb.start_soon(recoge())
    for i, q in muestras:
        while rng and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.i_ent.value, dut.q_ent.value, dut.val_ent.value = i & M, q & M, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return rec


@cocotb.test()
async def portadora(dut):
    """Portadora de 10 kHz a 240 kS/s y amplitud 20 000: c = A²·sen Δφ a ±2 LSB."""
    a, dphi = 20000, 2 * math.pi * 10e3 / 240e3
    muestras = [(round(a * math.cos(dphi * n)), round(a * math.sin(dphi * n))) for n in range(200)]
    rec = await flujo(dut, muestras)
    assert rec == modelo.producto(muestras)
    ideal = a * a * math.sin(dphi) / (1 << (W - 1))
    assert all(abs(c - ideal) <= 2 for c in rec[1:]), (rec[1:5], ideal)


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 40), con los extremos y un 20 % de huecos."""
    rng = random.Random(40)
    lim = 1 << (W - 1)
    muestras = [(-lim, -lim), (lim - 1, -lim), (-lim, lim - 1), (-lim, -lim)]
    muestras += [(rng.randrange(-lim, lim), rng.randrange(-lim, lim)) for _ in range(3000)]
    rec = await flujo(dut, muestras, huecos=0.2, rng=rng)
    assert rec == modelo.producto(muestras)
