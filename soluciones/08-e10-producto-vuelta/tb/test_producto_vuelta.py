"""Banco del ejercicio 10: y y desb bit a bit contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

W, F = 16, 15
UNO = 1 << F
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def compara(dut, pares):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.a.value, dut.b.value, dut.rst.value = 0, 0, 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    errores, d = [], modelo.LATENCIA - 1
    for k in range(len(pares) + d):
        if k < len(pares):
            dut.a.value, dut.b.value = pares[k]
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k >= d:
            a, b = pares[k - d]
            hw = (dut.y.value.to_signed(), int(dut.desb.value))
            if hw != modelo.producto(a, b, W, F):
                errores.append((a, b, hw))
        await Timer(1, unit="ns")
    assert not errores, f"{len(errores)} distintas, p. ej. {errores[:3]}"


@cocotb.test()
async def vuelta(dut):
    """−1·−1 = +1 no cabe en Q1.15: da la vuelta a −1 y levanta desb."""
    assert modelo.producto(MIN, MIN) == (MIN, 1)
    await compara(dut, [(MIN, MIN), (MAX, MAX), (MIN, MAX), (1, UNO >> 1), (3, UNO >> 1)])


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(8)
    v = lambda: rng.choice((MIN, MAX)) if rng.random() < 0.2 else rng.randint(MIN, MAX)  # noqa: E731
    await compara(dut, [(v(), v()) for _ in range(2000)])
