"""Banco del ejercicio 9: el mismo esquema que el de hdl/08b-producto-q."""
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
            if dut.y.value.to_signed() != modelo.producto(a, b, W, F):
                errores.append((a, b, dut.y.value.to_signed()))
        await Timer(1, unit="ns")
    assert not errores, f"{len(errores)} distintas, p. ej. {errores[:3]}"


@cocotb.test()
async def empates(dut):
    """Los empates suben: 0,5 → 1; 1,5 → 2; −0,5 → 0; −1,5 → −1. Y −1·−1 satura."""
    pares = [(1, UNO >> 1), (3, UNO >> 1), (-1, UNO >> 1), (-3, UNO >> 1), (MIN, MIN), (MAX, MIN)]
    assert [modelo.producto(a, b) for a, b in pares[:4]] == [1, 2, 0, -1]
    await compara(dut, pares)


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(8)
    await compara(dut, [(rng.randint(MIN, MAX), rng.randint(MIN, MAX)) for _ in range(2000)])
