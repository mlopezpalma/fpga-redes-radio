"""Banco del ejercicio 39.9: compara (I, Q) con modelo.ddc1(), bit a bit."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def recoge(dut, n, yi, yq):
    while len(yi) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.y_val.value:
            yi.append(dut.y_i.value.to_signed())
            yq.append(dut.y_q.value.to_signed())


async def pasa(dut, bits, fcw):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.b.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    ri, rq = modelo.ddc1(bits, fcw)
    yi, yq = [], []
    mon = cocotb.start_soon(recoge(dut, len(ri), yi, yq))
    dut.rst.value = 0
    for b in bits:
        dut.b.value = b
        await FallingEdge(dut.clk)
    for _ in range(60):
        await FallingEdge(dut.clk)
    mon.cancel()
    assert len(yi) == len(ri), (len(yi), len(ri))
    malas = sum((a != b) + (c != d) for a, b, c, d in zip(yi, ri, yq, rq))
    assert malas == 0, f"{malas} valores distintos del modelo"


@cocotb.test()
async def sigma_delta(dut):
    """Bits de un sigma-delta de primer orden con un tono a 0,1·fs; el NCO lo baja."""
    acc, bits = 0.0, []
    for n in range(4096):
        x = 0.5 * math.cos(2 * math.pi * 0.1 * n)
        b = 1 if acc >= 0 else 0
        acc += x - (1 if b else -1)
        bits.append(b)
    await pasa(dut, bits, modelo.DDC.fcw_de(-0.1 + 0.002, 1.0))


@cocotb.test()
async def aleatoria(dut):
    """Bits al azar (semilla 39) y una FCW al azar."""
    rng = random.Random(39)
    await pasa(dut, [rng.randrange(2) for _ in range(3072)], rng.randrange(1 << 32))
