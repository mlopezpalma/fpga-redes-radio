"""Banco del ejercicio 13.10: paquetes al azar con fuente y destino que se paran."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def flujo(dut, xs, us, p, q, rng):
    recibidos, i, pendiente = [], 0, False
    n_esperados = sum(us)
    while len(recibidos) < n_esperados:
        if not pendiente and i < len(xs) and rng.random() < p:
            pendiente = True
            dut.s_axis_tdata.value = xs[i]
            dut.s_axis_tlast.value = us[i]
        dut.s_axis_tvalid.value = int(pendiente)
        listo = int(rng.random() < q)
        dut.m_axis_tready.value = listo
        await ReadOnly()
        if int(dut.m_axis_tvalid.value) and listo:
            recibidos.append(dut.m_axis_tdata.value.to_signed())
        if pendiente and int(dut.s_axis_tready.value):
            pendiente = False
            i += 1
        await RisingEdge(dut.clk)
    dut.s_axis_tvalid.value = 0
    return recibidos


@cocotb.test()
async def paquetes(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.s_axis_tvalid.value = 0
    dut.m_axis_tready.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(1310)
    for p, q in ((1.0, 1.0), (0.5, 0.5), (1.0, 0.3), (0.3, 1.0)):
        xs, us = [], []
        for _ in range(200):
            n = rng.choice([1, 2, 3, 8, 50])
            xs += [rng.choice([-32768, 32767, rng.randrange(-32768, 32768)]) for _ in range(n)]
            us += [0] * (n - 1) + [1]
        assert await flujo(dut, xs, us, p, q, rng) == modelo.sumas(xs, us)
