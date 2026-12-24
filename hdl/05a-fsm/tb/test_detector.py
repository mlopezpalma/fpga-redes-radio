"""Banco cocotb del detector de 1011: compara estado a estado las dos salidas con modelo.detector()."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
import modelo  # noqa: E402
from traza import Traza  # noqa: E402


async def compara(dut, bits, traza=None):
    """Pone un bit por ciclo tras el flanco y lee las salidas a mitad de ciclo."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    _, mo_ref, me_ref = modelo.detector(bits)
    errores = []
    for k, b in enumerate(bits):
        dut.x.value = b
        await FallingEdge(dut.clk)
        mo, me = int(dut.moore.value), int(dut.mealy.value)
        if (mo, me) != (mo_ref[k], me_ref[k]):
            errores.append((k, mo, me, mo_ref[k], me_ref[k]))
        await RisingEdge(dut.clk)
    assert not errores, f"{len(errores)} ciclos distintos del modelo, el primero {errores[0]}"


@cocotb.test()
async def solapes(dut):
    """1011011 contiene dos 1011 que comparten un 1; 10111011 también."""
    await compara(dut, [int(c) for c in "0101101101110110100"])


@cocotb.test()
async def aleatoria(dut):
    """5000 bits al azar con semilla 5."""
    rng = random.Random(5)
    await compara(dut, [rng.randrange(2) for _ in range(5000)])


@cocotb.test()
async def traza(dut):
    """Traza para el diagrama de tiempos: reset y la secuencia 0101101101."""
    onehot = len(dut.estado.value) == 5 if hasattr(dut, "estado") else False
    senales = ["rst", "x", "estado", "moore", "mealy"] if onehot else ["rst", "x", "moore", "mealy"]
    t = Traza(dut, senales, "05a-fsm-detector")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(14))
    dut.x.value = 0
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    for b in [0, 1, 0, 1, 1, 0, 1, 1, 0, 1, 0, 0]:
        dut.x.value = b
        await RisingEdge(dut.clk)
    await captura
    if onehot:
        t.guarda()
