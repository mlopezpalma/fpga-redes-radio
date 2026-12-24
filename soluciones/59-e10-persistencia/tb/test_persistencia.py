"""Banco del ejercicio 53.10: alarma y tipo tras cada trama, bit a bit contra modelo.py."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo


async def ejecuta(dut, clases, rng=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val.value = 0
    dut.clase.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    sal, pend = [], list(clases)
    while pend or len(sal) < len(clases):
        await FallingEdge(dut.clk)
        if int(dut.val_sal.value):
            sal.append((int(dut.alarma.value), int(dut.tipo.value)))
        if pend and not (rng is not None and rng.random() < 0.3):
            dut.val.value, dut.clase.value = 1, pend.pop(0)
        else:
            dut.val.value = 0
    assert sal == modelo.persistencia(clases), "distinto del modelo"
    return sal


@cocotb.test()
async def golpe_y_vibracion(dut):
    """Un golpe suelto no dispara; tres vibraciones seguidas sí; tres normales la apagan."""
    sal = await ejecuta(dut, [0, 0, 1, 0, 0, 2, 2, 2, 2, 0, 0, 0, 0])
    assert [a for a, _ in sal] == [0] * 7 + [1, 1, 1, 1, 0, 0]


@cocotb.test()
async def aleatoria(dut):
    """Trescientas clases al azar, en rachas, con un 30 % de ciclos vacíos (semilla 53)."""
    rng = random.Random(53)
    c = []
    while len(c) < 300:
        c += [rng.randrange(4)] * rng.randrange(1, 6)
    await ejecuta(dut, c[:300], rng)
