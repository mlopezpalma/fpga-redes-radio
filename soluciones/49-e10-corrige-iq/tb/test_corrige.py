"""Banco de 49-e10: cada muestra contra el modelo, con huecos de val al azar, y la física del desfase."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo


async def ejecuta(dut, ms, cambia, retrasa, rng):
    cocotb.start_soon(Clock(dut.clk, 4, unit="ns").start())
    dut.cambia.value, dut.retrasa.value = cambia, retrasa
    dut.rst.value, dut.val.value = 1, 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    sal, k = [], 0
    while k < len(ms) or len(sal) < len(ms):
        v = k < len(ms) and rng.random() < 0.6
        dut.val.value = int(v)
        if v:
            dut.i.value, dut.q.value = ms[k]
            k += 1
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.val_o.value):
            sal.append((dut.i_o.value.to_signed(), dut.q_o.value.to_signed()))
        await Timer(1, unit="ns")
    return sal


@cocotb.test()
async def aleatoria(dut):
    """Las cuatro combinaciones con muestras al azar (semilla 44)."""
    rng = random.Random(44)
    for cambia in (0, 1):
        for retrasa in (0, 1):
            ms = [(rng.randrange(-2048, 2048), rng.randrange(-2048, 2048)) for _ in range(300)]
            assert await ejecuta(dut, ms, cambia, retrasa, rng) == modelo.corrige(ms, cambia, retrasa)


@cocotb.test()
async def desfase(dut):
    """Un tono con Q una muestra tarde: tras corregir, I y Q vuelven a ser las de un mismo instante."""
    rng = random.Random(4)
    n, f = 400, 0.07
    i = [round(2000 * math.cos(2 * math.pi * f * k)) for k in range(n)]
    q = [round(2000 * math.sin(2 * math.pi * f * k)) for k in range(n)]
    ms = list(zip(i[1:], q[:-1]))                 # llega I[n] con Q[n-1]
    sal = await ejecuta(dut, ms, 0, 1, rng)
    assert sal[1:] == list(zip(i[1:-1], q[1:-1]))
