"""Banco de 40-e10-ultrasonidos: ecos de longitud conocida, distancia bit a bit con el modelo."""
import random

import cocotb
from cocotb.utils import get_sim_time
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, ReadOnly, RisingEdge, Timer
import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.eco.value = 0
    dut.rst.value = 1
    await ClockCycles(dut.clk, 3)
    dut.rst.value = 0


async def eco(dut, n):
    """Un eco de n ciclos exactos, sincronizado con el flanco de bajada; devuelve la distancia."""
    await FallingEdge(dut.clk)
    dut.eco.value = 1
    await Timer(10 * n, unit="ns")
    dut.eco.value = 0
    for _ in range(6):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            d = dut.dist_mm.value.to_unsigned()
            await RisingEdge(dut.clk)
            return d
    raise AssertionError("val_sal no llega")


@cocotb.test()
async def distancias(dut):
    """2 cm, 1 m, 4 m y fuera de alcance; 1 m debe dar 1000 ± 1 mm."""
    await arranca(dut)
    for metros in (0.02, 1.0, 4.0):
        n = round(2 * metros / modelo.C * modelo.F_CLK)
        d = await eco(dut, n)
        assert d == modelo.distancia(n), f"{n} ciclos: {d} frente a {modelo.distancia(n)}"
        assert abs(d - 1000 * metros) <= 1, f"{metros} m mide {d} mm"
    assert await eco(dut, modelo.TMAX + 100) == modelo.FUERA


@cocotb.test()
async def aleatoria(dut):
    """40 ecos de longitud al azar (semilla 35)."""
    await arranca(dut)
    rng = random.Random(35)
    for _ in range(40):
        n = rng.randrange(1, modelo.TMAX + 1000)
        assert await eco(dut, n) == modelo.distancia(n)
        await ClockCycles(dut.clk, rng.randrange(1, 50))


@cocotb.test()
async def disparo(dut):
    """El disparo dura 10 µs y se repite cada 60 ms."""
    await arranca(dut)
    await RisingEdge(dut.disparo)
    t0 = get_sim_time(unit="ns")
    await FallingEdge(dut.disparo)
    t1 = get_sim_time(unit="ns")
    await RisingEdge(dut.disparo)
    t2 = get_sim_time(unit="ns")
    assert t1 - t0 == 10 * modelo.T_DISP and t2 - t0 == 10 * modelo.PERIODO
