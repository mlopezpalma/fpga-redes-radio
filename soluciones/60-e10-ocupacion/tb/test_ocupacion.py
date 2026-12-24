"""Banco de la solución 54.10: los contadores de ocupación, bit a bit con modelo.ocupacion()."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, ReadOnly, RisingEdge

import modelo


async def pasa(dut, mascaras, hueco):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ocu_val.value = 0
    dut.ocu_mask.value = 0
    await ClockCycles(dut.clk, 3)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    sal = []

    async def recoge():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.sal_val.value:
                sal.append((int(dut.sal_c.value), int(dut.sal_n.value)))
    mon = cocotb.start_soon(recoge())
    for m in mascaras:
        dut.ocu_val.value = 1
        dut.ocu_mask.value = m
        await FallingEdge(dut.clk)
        dut.ocu_val.value = 0
        await ClockCycles(dut.clk, hueco, rising=False)
    await ClockCycles(dut.clk, modelo.C + 4, rising=False)
    mon.cancel()
    esperado = modelo.ocupacion(mascaras)
    assert [c for c, _ in sal] == list(range(1, modelo.C + 1)) * len(esperado), "orden de los canales"
    assert [n for _, n in sal] == [v for g in esperado for v in g], "contadores distintos del modelo"


@cocotb.test()
async def aleatoria(dut):
    """Tres grupos de 256 máscaras aleatorias (semilla 54), cada canal con su probabilidad."""
    rnd = random.Random(54)
    p = [rnd.random() for _ in range(modelo.C)]
    ms = [sum((rnd.random() < p[j]) << j for j in range(modelo.C)) for _ in range(3 << modelo.K)]
    await pasa(dut, ms, modelo.C + 2)


@cocotb.test()
async def extremos(dut):
    """Canales siempre libres y siempre ocupados: 0 y 2^K, el contador lleno."""
    await pasa(dut, [0x5555] * (1 << modelo.K), modelo.C + 2)
