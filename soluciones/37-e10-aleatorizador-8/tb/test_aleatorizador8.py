"""Banco del ejercicio 32.10: ocho bits por ciclo, contra el modelo de un bit de 37c."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo as M


async def pasa(dut, palabras, semilla, autosinc, deshacer):
    dut.autosinc.value, dut.deshacer.value = autosinc, deshacer
    dut.semilla.value, dut.carga.value = semilla, 1
    await RisingEdge(dut.clk)
    dut.carga.value = 0
    sal = []
    for p in palabras:
        dut.x_val.value, dut.x.value = 1, p
        await RisingEdge(dut.clk)
        await ReadOnly()
        sal.append(dut.y.value.to_unsigned())
        await Timer(1, unit="ns")
    dut.x_val.value = 0
    return sal


@cocotb.test()
async def aleatoria(dut):
    """La norma 802.11 con ceros y veinte tramas al azar en los tres modos (semilla 32)."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("carga", "semilla", "autosinc", "deshacer", "x_val", "x"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    sal = await pasa(dut, [0] * 16, 0x7F, 0, 0)
    assert M.a_bits(sal)[:127] == M.A.secuencia_80211()
    rng = random.Random(32)
    for _ in range(20):
        pal = [rng.randrange(256) for _ in range(rng.randrange(1, 40))]
        sem, a, d = rng.randrange(1, 128), rng.getrandbits(1), rng.getrandbits(1)
        assert await pasa(dut, pal, sem, a, d) == M.procesa(pal, sem, a, d)
