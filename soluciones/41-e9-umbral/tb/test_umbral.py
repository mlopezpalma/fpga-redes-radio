"""Banco del ejercicio 36.9: compara (fiable, disp, sad) con el modelo, bit a bit."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("val_e", "sof_e", "izq_e", "der_e"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, izq, der, rng=None, hueco=0.0):
    ref = modelo.estereo_umbral(izq, der)
    out = []

    async def recoge():
        while len(out) < len(ref):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_s.value == 1:
                out.append((int(dut.fiable_s.value), dut.disp_s.value.to_unsigned(),
                            dut.sad_s.value.to_unsigned()))
    tarea = cocotb.start_soon(recoge())
    for y in range(len(izq)):
        for x in range(len(izq[0])):
            while rng is not None and rng.random() < hueco:
                dut.val_e.value = 0
                await RisingEdge(dut.clk)
            dut.val_e.value = 1
            dut.sof_e.value = int(x == 0 and y == 0)
            dut.izq_e.value = int(izq[y][x])
            dut.der_e.value = int(der[y][x])
            await RisingEdge(dut.clk)
    dut.val_e.value = 0
    await tarea
    await RisingEdge(dut.clk)
    malos = sum(o != r for o, r in zip(out, ref))
    assert malos == 0, f"{malos} salidas distintas"
    return out


@cocotb.test()
async def ruido_fuerte(dut):
    """Escena con σ = 20: parte de las ventanas superan el umbral y salen no fiables."""
    izq, der, _ = modelo.sad.escena(sigma=20)
    await arranca(dut)
    out = await compara(dut, izq, der)
    no = sum(1 for f, _, s in out if not f and s > modelo.UMBRAL)
    assert no > 0


@cocotb.test()
async def aleatoria(dut):
    """Dos imágenes aleatorias de 160 × 8 con un 20 % de huecos (semilla 36)."""
    rng = np.random.default_rng(36)
    await arranca(dut)
    for _ in range(2):
        await compara(dut, rng.integers(0, 256, (8, 160)), rng.integers(0, 256, (8, 160)),
                      random.Random(36), 0.2)
