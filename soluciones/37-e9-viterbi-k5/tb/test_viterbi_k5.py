"""Banco del ejercicio 32.9: el Viterbi con K = 5 contra su modelo, bit a bit y en orden."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo as M


async def trama(dut, r0s, r1s):
    dut.inicio.value = 1
    await RisingEdge(dut.clk)
    dut.inicio.value = 0
    for a, b in zip(r0s, r1s):
        dut.val_ent.value, dut.r0.value, dut.r1.value = 1, a, b
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    dut.fin.value = 1
    await RisingEdge(dut.clk)
    dut.fin.value = 0
    sal = []
    for _ in range(len(r0s) + 6):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.val_sal.value):
            sal.append((dut.pos_sal.value.to_unsigned(), int(dut.bit_sal.value)))
    await Timer(1, unit="ns")
    return sal


@cocotb.test()
async def aleatoria(dut):
    """Una trama limpia y diez con ruido de 0 a 6 dB (semilla 32)."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("inicio", "val_ent", "r0", "r1", "fin"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(32)
    info = [rng.getrandbits(1) for _ in range(80)]
    c = M.codifica(info + [0] * (M.K - 1))
    r0, r1 = [M.LMAX * a for a, _ in c], [M.LMAX * b for _, b in c]
    sal = await trama(dut, r0, r1)
    assert [b for _, b in reversed(sal)] == info
    for _ in range(10):
        info = [rng.getrandbits(1) for _ in range(rng.randrange(8, (1 << M.A) - M.K))]
        c = M.codifica(info + [0] * (M.K - 1))
        sigma = math.sqrt(1 / (10 ** (rng.uniform(0, 6) / 10)))
        r0 = [M.cuantifica(1 - 2 * a + rng.gauss(0, sigma)) for a, _ in c]
        r1 = [M.cuantifica(1 - 2 * b + rng.gauss(0, sigma)) for _, b in c]
        assert await trama(dut, r0, r1) == M.viterbi(r0, r1)
