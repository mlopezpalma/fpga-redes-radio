"""Banco de la solución 48.9: 200 imágenes de prueba, bit a bit contra el modelo, y ciclos con P = 4."""
import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
from cocotb.utils import get_sim_time

import modelo
from modelo import mnist


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_dato.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def clasifica(dut, img):
    for pal in modelo.palabras_imagen(img):
        dut.ent_val.value = 1
        dut.ent_dato.value = pal
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    t0 = get_sim_time("ns")
    await RisingEdge(dut.val_sal)
    await ReadOnly()
    r = (int(dut.clase.value), dut.punt.value.to_signed(), round((get_sim_time("ns") - t0) / 10))
    await RisingEdge(dut.clk)
    return r


@cocotb.test()
async def doscientas(dut):
    X, _ = mnist.cargar("test")
    X = X[:200]
    clase, punt, _, _ = modelo.inferencia(X)
    await arranca(dut)
    for k, img in enumerate(X):
        c, p, ciclos = await clasifica(dut, img)
        assert (c, p) == (clase[k], punt[k]), f"imagen {k}: ({c}, {p}) y el modelo ({clase[k]}, {punt[k]})"
        assert ciclos == modelo.ciclos(), f"{ciclos} ciclos; la ecuación da {modelo.ciclos()}"


@cocotb.test()
async def ruido(dut):
    rng = np.random.default_rng(49)
    X = rng.integers(0, 256, (10, 784))
    clase, punt, _, _ = modelo.inferencia(X)
    await arranca(dut)
    for k, img in enumerate(X):
        c, p, _ = await clasifica(dut, img)
        assert (c, p) == (clase[k], punt[k])
