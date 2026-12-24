"""Banco del ejercicio 13.9: el contador de ciclos leído por AXI4-Lite.

Reutiliza el maestro y el modelo de hdl/13a-axi-lite. El contador se captura en el flanco
en que se acepta AR: dos lecturas seguidas con un maestro que no espera distan
CICLOS_LECTURA ciclos, y una escritura en medio añade CICLOS_ESCRITURA.
"""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

sys.path[:0] = [str(Path(__file__).resolve().parents[3] / "hdl" / "13a-axi-lite"),
                str(Path(__file__).resolve().parents[3] / "hdl" / "13a-axi-lite" / "tb")]
import modelo  # noqa: E402
from maestro import MaestroAxiLite  # noqa: E402


async def arranca(dut, p=1.0, q=1.0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroAxiLite(dut, p, q)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m


@cocotb.test()
async def diferencias(dut):
    m = await arranca(dut)
    c0, r0, _ = await m.lee(0x1C)
    c1, _, _ = await m.lee(0x1C)
    await m.escribe(0x08, 7)
    c2, _, _ = await m.lee(0x1C)
    assert r0 == modelo.OKAY
    assert c1 - c0 == modelo.CICLOS_LECTURA
    assert c2 - c1 == modelo.CICLOS_LECTURA + modelo.CICLOS_ESCRITURA
    assert (await m.escribe(0x1C, 0))[0] == modelo.SLVERR


@cocotb.test()
async def resto_igual(dut):
    """Los demás registros siguen igual que en 13a: 1000 operaciones contra el modelo."""
    m, ref = await arranca(dut, 0.7, 0.6), modelo.Periferico()
    rng = random.Random(139)
    anterior = -1
    for _ in range(1000):
        d = rng.randrange(8) * 4
        if rng.random() < 0.5 and d != 0x1C:
            dato, strb = rng.randrange(1 << 32), rng.randrange(16)
            if d == 0x04:
                dato &= 3
            assert (await m.escribe(d, dato, strb))[0] == ref.escribe(d, dato, strb)
        elif d == 0x1C:
            c, r, _ = await m.lee(d)
            assert r == modelo.OKAY and c > anterior
            anterior = c
        else:
            dato, r, _ = await m.lee(d)
            assert (dato, r) == ref.lee(d)
