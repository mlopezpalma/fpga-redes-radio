"""Banco del filtro de un polo (ejercicio 22.10): bit a bit contra el modelo, escalón y ruido."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

W = 16


async def flujo(dut, xs, rng=None, huecos=0.0, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    K = int(dut.K.value)
    dut.rst.value, dut.val_ent.value, dut.x.value = 1, 0, 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    esperadas, recibidas = modelo.suavizado(xs, W, K), []

    async def recoge():
        while len(recibidas) < len(xs):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append(dut.y.value.to_signed())

    tarea = cocotb.start_soon(recoge())
    for x in xs:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.x.value, dut.val_ent.value = x, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    await RisingEdge(dut.clk)
    assert recibidas == esperadas, "salidas distintas del modelo"
    return recibidas


@cocotb.test()
async def escalon(dut):
    """Escalón de 10 000: la salida llega a 10 000 exactos (ganancia 1 en continua)."""
    y = await flujo(dut, [10000] * 400)
    assert y[-1] == 10000
    await flujo(dut, [-(1 << (W - 1))] * 400, reloj=False)   # el extremo negativo no desborda


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 22) con un 20 % de huecos."""
    rng = random.Random(22)
    xs = [rng.randrange(-(1 << (W - 1)), 1 << (W - 1)) for _ in range(3000)]
    await flujo(dut, xs, rng, 0.2)
