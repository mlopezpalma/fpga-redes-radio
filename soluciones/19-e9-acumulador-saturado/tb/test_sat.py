"""Banco del ejercicio 19.9: ACC satura en ±2³¹ en vez de dar la vuelta."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

import modelo
from maestro_wb import MaestroWb


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroWb(dut)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m, modelo.Acelerador()


async def escribe(m, ref, adr, dato, sel=0xF):
    await m.escribe(adr, dato, sel)
    ref.escribe(adr, dato, sel)


async def compara(m, ref, adr):
    v = await m.lee(adr)
    assert v == ref.lee(adr), f"registro {adr}: {v:#010x} != {ref.lee(adr):#010x}"


@cocotb.test()
async def satura(dut):
    """32 770 sumas de 65 536 llegan a 2³¹ − 1 y se quedan; luego bajan y saturan abajo."""
    m, ref = await arranca(dut)
    await escribe(m, ref, 2, 0x80808080)
    for k in range(32770):
        await escribe(m, ref, 3, 0x80808080)
        if k > 32760:
            await compara(m, ref, 4)
    assert ref.acc == 0x7FFFFFFF
    await escribe(m, ref, 3, 0x7F7F7F7F)              # −128·127·4: baja de 2³¹ − 1
    await compara(m, ref, 4)
    await escribe(m, ref, 1, 1)
    await escribe(m, ref, 2, 0x7F7F7F7F)
    for k in range(66100):                            # hacia −2³¹
        await escribe(m, ref, 3, 0x80808080)
    await compara(m, ref, 4)
    assert ref.acc == 0x80000000
    await compara(m, ref, 7)


@cocotb.test()
async def aleatoria(dut):
    """2000 accesos al azar (semilla 19) contra el modelo saturado."""
    m, ref = await arranca(dut)
    rng = random.Random(19)
    for _ in range(2000):
        adr = rng.randrange(8)
        if rng.random() < 0.55:
            dato = rng.getrandbits(32) & (1 if adr == 1 and rng.random() < 0.05 else
                                          0 if adr == 1 else 0xFFFFFFFF)
            await escribe(m, ref, adr, dato)
        else:
            await compara(m, ref, adr)
