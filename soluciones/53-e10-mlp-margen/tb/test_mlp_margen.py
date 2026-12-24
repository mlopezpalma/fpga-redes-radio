"""Banco de la solución 48.10: clase, segunda clase y margen, bit a bit contra el modelo."""
import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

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


async def compara(dut, X):
    ref = modelo.inferencia(X)
    for k, img in enumerate(X):
        for pal in modelo.palabras_imagen(img):
            dut.ent_val.value = 1
            dut.ent_dato.value = pal
            await RisingEdge(dut.clk)
        dut.ent_val.value = 0
        await RisingEdge(dut.val_sal)
        await ReadOnly()
        hw = (int(dut.clase.value), dut.punt.value.to_signed(), int(dut.clase2.value),
              int(dut.margen.value))
        assert hw == tuple(int(r[k]) for r in ref), f"imagen {k}: {hw} y el modelo {[r[k] for r in ref]}"
        await RisingEdge(dut.clk)


@cocotb.test()
async def doscientas(dut):
    X, _ = mnist.cargar("test")
    await arranca(dut)
    await compara(dut, X[:200])


@cocotb.test()
async def extremos(dut):
    tablero = (np.indices((28, 28)).sum(0) % 2 * 255).reshape(-1)
    X = np.array([np.zeros(784), np.full(784, 255), tablero, 255 - tablero], np.int64)
    await arranca(dut)
    await compara(dut, X)
