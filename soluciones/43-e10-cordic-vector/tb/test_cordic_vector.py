"""Banco del ejercicio 38.10: bit a bit contra el modelo, y la física (atan2)."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

W = modelo.W
M = (1 << W) - 1


async def flujo(dut, muestras):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.val_ent.value = 1, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    rec = []

    async def recoge():
        while len(rec) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                rec.append((dut.x_sal.value.to_signed(), dut.z_sal.value.to_signed()))
    tarea = cocotb.start_soon(recoge())
    for x, y in muestras:
        dut.x_ent.value, dut.y_ent.value, dut.val_ent.value = x & M, y & M, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return rec


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(38)
    lim = 1 << (W - 1)
    muestras = [(rng.randrange(-lim, lim), rng.randrange(-lim, lim)) for _ in range(3000)]
    muestras += [(20000, 0), (-20000, 0), (0, 20000), (0, -20000), (-20000, 1), (-20000, -1)]
    rec = await flujo(dut, muestras)
    assert rec == [modelo.vector(x, y) for x, y in muestras]
    g = modelo.ganancia()
    for (x, y), (mod, fase) in zip(muestras, rec):
        r = math.hypot(x, y)
        if r < 1000:
            continue
        err = (fase - math.atan2(y, x) * (1 << W) / (2 * math.pi) + (1 << (W - 1))) % (1 << W)
        assert abs(err - (1 << (W - 1))) <= 3, (x, y, fase)
        assert abs(mod - g * r) <= 4, (x, y, mod)
