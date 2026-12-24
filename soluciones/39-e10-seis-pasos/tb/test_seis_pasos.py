"""Banco de 39-e10-seis-pasos: puertas bit a bit contra modelo.py."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def corre(dut, entradas):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.hall.value = dut.sentido.value = dut.pwm.value = 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    salida = []
    for codigo, sentido, pwm in entradas:
        dut.hall.value, dut.sentido.value, dut.pwm.value = codigo, sentido, pwm
        await RisingEdge(dut.clk)
        await ReadOnly()
        salida.append((int(dut.puertas.value), int(dut.error.value)))
        await FallingEdge(dut.clk)
    return salida


@cocotb.test()
async def una_vuelta(dut):
    """El rotor gira dos vueltas eléctricas en cada sentido, pwm a 1."""
    entradas = []
    for sentido in (0, 1):
        for g in range(0, 720, 5):
            h = modelo.hall(g)
            entradas.append((h[0] * 4 + h[1] * 2 + h[2], sentido, 1))
    salida = await corre(dut, entradas)
    assert salida == modelo.secuencia(entradas)
    # la física: en cada paso, fem(fase alta) − fem(fase baja) ≥ √3/2·1
    for (codigo, sentido, _), (p, e) in zip(entradas[1:], salida[1:]):
        g = 60 + 60 * [5, 4, 6, 2, 3, 1].index(codigo)
        alta, baja = modelo.TABLA[codigo]
        fem = [math.sin(math.radians(g - d)) for d in modelo.DESFASE]
        assert (fem[alta] - fem[baja]) > 1.7 and e == 0


@cocotb.test()
async def aleatoria(dut):
    """Códigos, sentido y pwm al azar (semilla 34), incluidos 000 y 111."""
    rng = random.Random(34)
    entradas = [(rng.randrange(8), rng.randrange(2), rng.randrange(2))
                for _ in range(3000)]
    salida = await corre(dut, entradas)
    assert salida == modelo.secuencia(entradas)
    for p, _ in salida:   # nunca arriba y abajo de la misma rama
        assert all(((p >> (2 * k)) & 3) != 3 for k in range(3))
