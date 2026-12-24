"""Banco de 21-e9: el PWM de 21a por Wishbone, contra el modelo de registros."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import modelo  # noqa: E402
from maestro_wb import MaestroWb  # noqa: E402


async def arranca(dut, hueco=0.0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroWb(dut, hueco, semilla=21)
    m.err = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m


@cocotb.test()
async def registros_al_azar(dut):
    """3000 accesos al azar con EN = 0 (semilla 21): datos, SEL y ERR."""
    m, ref = await arranca(dut, hueco=0.3), modelo.Registros()
    ref.ro[("CUENTA", "VALOR")] = 0
    rng = random.Random(21)
    for _ in range(3000):
        i = rng.randrange(16)
        if rng.random() < 0.5:
            dato, sel = rng.randrange(1 << 32), rng.randrange(16)
            if i == 1:
                dato &= ~1                  # EN = 0: el núcleo quieto
            await m.escribe(4 * i, dato, sel)
            assert m.err == (ref.escribe(i, dato, sel) == modelo.SLVERR)
        else:
            leido = await m.lee(4 * i)
            v, r = ref.lee(i)
            assert m.err == (r == modelo.SLVERR)
            if not m.err:
                assert leido == v, f"reg {i}: {leido:#x} != {v:#x}"


@cocotb.test()
async def pwm_y_ciclos(dut):
    """PERIODO = 7, CMP0 = 3: 3 de cada 8 ciclos a 1; ciclos de cada acceso."""
    m = await arranca(dut)
    _, ce = await m.acceso(0x0C, 1, 7)
    leido, cl = await m.acceso(0x00, 0)
    assert leido == 0x21A0_0100
    dut._log.info(f"escritura {ce} ciclos, lectura {cl} ciclos hasta el ACK")
    assert (ce, cl) == (4, 4), (ce, cl)   # medido en la simulación
    await m.escribe(0x14, 3)
    await m.escribe(0x04, 1)
    for _ in range(5):
        await RisingEdge(dut.clk)
    altos = 0
    for _ in range(80):
        await RisingEdge(dut.clk)
        await ReadOnly()
        altos += int(dut.pwm_o.value) & 1
    assert altos == round(80 * modelo.ciclo_de_trabajo(3, 7))
