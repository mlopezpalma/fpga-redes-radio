"""Banco del tambor de Karplus-Strong: bit a bit con el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

import modelo


async def golpe(dut, ref, d, g, n, rng):
    for k in range(n):
        dut.d.value, dut.g.value, dut.pulsa.value, dut.val_ent.value = d, g, int(k == 0), 1
        await RisingEdge(dut.clk)
        dut.val_ent.value = 0
        dut.pulsa.value = 0
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                break
        y = dut.y.value.to_signed()
        await RisingEdge(dut.clk)
        for _ in range(rng.randrange(0, 3)):
            await RisingEdge(dut.clk)
        r = ref.muestra(d, g, k == 0)
        assert y == r, f"muestra {k}: {y} != {r} (d = {d}, g = {g})"


@cocotb.test()
async def golpes(dut):
    """Cuatro golpes al azar (semilla 26) de 800 muestras."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value, dut.pulsa.value, dut.d.value, dut.g.value, dut.rst.value = 0, 0, 2, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    ref = modelo.Tambor()
    rng = random.Random(26)
    for _ in range(4):
        await golpe(dut, ref, rng.randrange(2, 1024), rng.randrange(60000, 65536), 800, rng)
