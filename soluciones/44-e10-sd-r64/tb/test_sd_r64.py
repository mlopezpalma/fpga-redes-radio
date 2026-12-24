"""Banco del ejercicio 39.10: el bucle RC y el comparador en Python, la salida bit a bit con el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def bucle(dut, v_in, ciclos):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    bu = modelo.Bucle()
    dut.comp.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    bits, ys = [], []
    for n in range(ciclos):
        dut.comp.value = bu.decide(v_in(n) if callable(v_in) else v_in)
        await RisingEdge(dut.clk)
        await ReadOnly()
        b = int(dut.fb.value)
        bits.append(b)
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())
        await FallingEdge(dut.clk)
        bu.avanza(b)
    ref = modelo.salida(bits)
    assert len(ys) > 0 and len(ys) >= len(ref) - 1, (len(ys), len(ref))
    assert all(a == b for a, b in zip(ys, ref)), "salidas distintas del modelo"
    return ys


@cocotb.test()
async def continua(dut):
    """1,25 V: la media de la salida, en voltios, a menos de 5 mV de la esperada (12 bits, R = 64)."""
    ys = await bucle(dut, 1.25, 200 * modelo.R)
    med = sum(ys[20:]) / len(ys[20:])
    assert abs(modelo.tension(med) - modelo.tension_esperada(1.25)) < 5e-3, modelo.tension(med)


@cocotb.test()
async def aleatoria(dut):
    """Escalones de tensión al azar (semilla 39)."""
    rng = random.Random(39)
    niveles = [rng.uniform(0.3, 3.0) for _ in range(10)]
    await bucle(dut, lambda n: niveles[n // 600], 6000)
