"""Banco del decodificador: el codificador del modelo de 32b genera los caracteres
(460 de datos y 4 de control, y una secuencia aleatoria) y la salida debe devolver
el byte o el control de partida."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge
import modelo

T = modelo.TMDS


async def corre(dut, entradas):
    """entradas: (de, c, d) que se codifican con el modelo y se decodifican en el HDL."""
    qs, _ = T.secuencia(entradas)
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.q.value = 1, 0
    for _ in range(3):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    errores = 0
    for k in range(len(qs) + 1):
        if k >= 1:
            de, c, d = entradas[k - 1]
            errores += int(dut.de.value) != de
            if de:
                errores += int(dut.d.value) != d
            else:
                errores += int(dut.c.value) != c
        dut.q.value = qs[k] if k < len(qs) else 0
        await FallingEdge(dut.clk)
    assert errores == 0, f"{errores} salidas distintas de la entrada del codificador"


@cocotb.test()
async def todos_los_caracteres(dut):
    ent = [(0, c, 0) for c in range(4)]
    for cnt in range(-8, 9, 2):          # los 256 bytes desde distintas disparidades
        rng = random.Random(cnt)
        ent += [(1, 0, rng.randrange(256)) for _ in range(8)] + [(1, 0, d) for d in range(256)]
    await corre(dut, ent)


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(27)
    ent = []
    while len(ent) < 10000:
        if rng.random() < 0.7:
            ent += [(1, 0, rng.randrange(256)) for _ in range(rng.randrange(1, 200))]
        else:
            ent += [(0, rng.randrange(4), 0)] * rng.randrange(1, 10)
    await corre(dut, ent)
