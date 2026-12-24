"""Banco cocotb de la FIFO síncrona: cada ciclo compara dout, valido, llena, vacia y ocupacion con el modelo."""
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

AW = 4


async def compara(dut, entradas):
    """Pone las entradas tras cada flanco y lee las salidas a mitad del ciclo siguiente."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.esc.value, dut.lee.value, dut.din.value = 0, 0, 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    ref = modelo.simula(entradas, AW)
    errores = []
    for k, (esc, din, lee) in enumerate(entradas):
        dut.esc.value, dut.din.value, dut.lee.value = esc, din, lee
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)
        val = int(dut.valido.value)
        hw = (int(dut.dout.value) if val else None, val, int(dut.llena.value), int(dut.vacia.value),
              int(dut.ocupacion.value))
        if hw != ref[k]:
            errores.append((k, hw, ref[k]))
    assert not errores, f"{len(errores)} ciclos distintos del modelo, el primero {errores[0]}"


@cocotb.test()
async def llenar_y_vaciar(dut):
    """Escribe 20 palabras (solo caben 16: las 4 últimas se ignoran) y luego lee 20."""
    ent = [(1, 0xA0 + k, 0) for k in range(20)] + [(0, 0, 1) for _ in range(20)]
    await compara(dut, ent)


@cocotb.test()
async def a_la_vez(dut):
    """Escribe y lee en el mismo ciclo con la FIFO vacía, a medias y llena."""
    ent = [(1, k, 1) for k in range(6)] + [(1, 0x40 + k, 0) for k in range(17)] + \
          [(1, 0x80 + k, 1) for k in range(8)] + [(0, 0, 1) for _ in range(20)]
    await compara(dut, ent)


@cocotb.test()
async def aleatoria(dut):
    """6000 ciclos con probabilidades de escritura y lectura cambiantes (semilla 5)."""
    rng = random.Random(5)
    ent = []
    for p, q in ((0.7, 0.4), (0.4, 0.7), (0.5, 0.5), (0.9, 0.9)):
        ent += [(int(rng.random() < p), rng.randrange(256), int(rng.random() < q)) for _ in range(1500)]
    await compara(dut, ent)


@cocotb.test()
async def traza(dut):
    """Traza para el diagrama de tiempos: tres escrituras, lecturas solapadas y vaciado."""
    t = Traza(dut, ["esc", "din", "lee", "dout", "valido", "vacia", "ocupacion"], "05b-fifo-sincrona")
    captura = cocotb.start_soon(t.captura(18))
    ent = [(1, 0x11, 0), (1, 0x22, 0), (1, 0x33, 0), (0, 0, 1), (1, 0x44, 1), (0, 0, 0),
           (0, 0, 1), (0, 0, 1), (0, 0, 1), (0, 0, 1), (0, 0, 0), (0, 0, 0)]
    await compara(dut, ent)
    await captura
    t.guarda()
