"""Banco cocotb de 06b-contador: el bit alto, ciclo a ciclo, contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo


async def compara(dut, n_ciclos, reloj=True):
    w = int(dut.W.value)
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    errores = 0
    for n in range(1, n_ciclos + 1):
        await RisingEdge(dut.clk)
        await ReadOnly()
        errores += int(dut.alto.value) != modelo.alto(n, w)
    await RisingEdge(dut.clk)
    return errores


@cocotb.test()
async def cuenta(dut):
    """Con W = 6 (parámetro del banco) el bit alto da la vuelta dos veces en 128 ciclos."""
    assert await compara(dut, 130) == 0


@cocotb.test()
async def aleatoria(dut):
    """Resets en instantes al azar (semilla 6): tras cada uno, la cuenta vuelve a empezar."""
    rng = random.Random(6)
    for k in range(5):
        assert await compara(dut, rng.randint(1, 200), reloj=(k == 0)) == 0
