"""Banco cocotb del codificador convolucional de 37b: contra modelo.codifica(), bit a bit."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo


@cocotb.test()
async def aleatoria(dut):
    """Tramas al azar (semilla 32), con inicio entre ellas y un 20 % de ciclos sin dato."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.inicio.value, dut.val_ent.value, dut.u.value = 1, 0, 0, 0
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(32)
    for _ in range(20):
        bits = [rng.getrandbits(1) for _ in range(rng.randrange(1, 100))]
        dut.inicio.value = 1
        await RisingEdge(dut.clk)
        dut.inicio.value = 0
        sal = []
        for b in bits:
            while rng.random() < 0.2:
                dut.val_ent.value = 0
                await RisingEdge(dut.clk)
            dut.val_ent.value, dut.u.value = 1, b
            await RisingEdge(dut.clk)
            await ReadOnly()
            assert int(dut.val_sal.value) == 1
            sal.append((int(dut.c0.value), int(dut.c1.value)))
            await Timer(1, unit="ns")
        dut.val_ent.value = 0
        assert sal == modelo.codifica(bits)
