"""Banco de 40-e9-complementario-k: bit a bit con el modelo, con k cambiando en marcha."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge
import modelo


@cocotb.test()
async def aleatoria(dut):
    """4000 muestras al azar (semilla 35); k cambia cada 100 muestras y recorre 1..15."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.rst.value = 1
    await ClockCycles(dut.clk, 3)
    dut.rst.value = 0
    rng, m, errores = random.Random(35), modelo.Complementario(), 0
    b0 = rng.randrange(-2000, 2000)
    dut.b0.value = b0
    for i in range(4000):
        if i % 100 == 0:
            k = 1 + (i // 100) % 15 if i < 1500 else rng.randrange(1, 16)
        w = rng.randrange(-32768, 32768) if rng.random() < 0.05 else rng.randrange(-500, 500)
        z = rng.randrange(-(1 << 31), 1 << 31) if rng.random() < 0.02 else rng.randrange(-(1 << 22), 1 << 22)
        dut.k.value, dut.w.value, dut.z.value, dut.val_ent.value = k, w, z, 1
        await RisingEdge(dut.clk)
        dut.val_ent.value = 0
        await ReadOnly()
        errores += dut.theta.value.to_signed() != m.paso(w, z, b0, k)
        await RisingEdge(dut.clk)
    assert errores == 0, f"{errores} muestras distintas del modelo"


@cocotb.test()
async def arranque_rapido(dut):
    """Con k = 2 un escalón de z llega al 99 % en unas 16 muestras; con k = 8, en unas 1180."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for k, max_muestras in ((2, 20), (8, 1300)):
        dut.val_ent.value, dut.b0.value, dut.w.value = 0, 0, 0
        dut.rst.value = 1
        await ClockCycles(dut.clk, 3)
        dut.rst.value = 0
        dut.k.value, dut.z.value = k, 100_000
        for n in range(1, 5000):
            dut.val_ent.value = 1
            await RisingEdge(dut.clk)
            dut.val_ent.value = 0
            await ReadOnly()
            if dut.theta.value.to_signed() >= 99_000:
                break
            await RisingEdge(dut.clk)
        await RisingEdge(dut.clk)
        assert n <= max_muestras, f"k = {k}: {n} muestras para llegar al 99 %"
