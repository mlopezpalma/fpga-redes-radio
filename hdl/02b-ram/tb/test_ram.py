"""Banco cocotb de la RAM: compara rdata y rval con el modelo en cada ciclo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

AW, W = 10, 16   # los de fpga.yaml


async def reinicia(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.we.value, dut.re.value = 0, 0
    dut.waddr.value, dut.wdata.value, dut.raddr.value = 0, 0, 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas, previas=()):
    """Una entrada por ciclo; la salida de cada flanco se compara con el modelo.
    previas: entradas ya ejecutadas desde el reset, para que el modelo conozca la memoria."""
    previas = list(previas)
    ref = modelo.ram(previas + entradas, AW)[len(previas):]
    errores = 0
    for k, (we, waddr, wdata, re, raddr) in enumerate(entradas):
        dut.we.value, dut.waddr.value, dut.wdata.value = we, waddr, wdata
        dut.re.value, dut.raddr.value = re, raddr
        await RisingEdge(dut.clk)
        await ReadOnly()
        dato, val = ref[k]
        errores += int(dut.rval.value) != val
        if dato is not None:
            errores += dut.rdata.value.to_unsigned() != dato
        await Timer(1, unit="ns")
    dut.we.value, dut.re.value = 0, 0
    assert errores == 0, f"{errores} ciclos distintos del modelo"
    return previas + entradas


@cocotb.test()
async def llena_y_lee(dut):
    """Escribe las 1024 posiciones y las lee todas: cada palabra vale lo escrito."""
    await reinicia(dut)
    n = 1 << AW
    ent = [(1, k, (k * 40503) & 0xFFFF, 0, 0) for k in range(n)]
    ent += [(0, 0, 0, 1, k) for k in range(n)] + [(0, 0, 0, 0, 0)]
    await ejecuta(dut, ent)


@cocotb.test()
async def lee_mientras_escribe(dut):
    """Leer y escribir la misma dirección en el mismo ciclo da el dato anterior."""
    await reinicia(dut)
    ent = [(1, 5, 0x1111, 0, 0), (1, 5, 0x2222, 1, 5), (0, 0, 0, 1, 5), (1, 5, 0x3333, 1, 5),
           (0, 0, 0, 1, 5), (0, 0, 0, 0, 0)]
    await ejecuta(dut, ent)


@cocotb.test()
async def aleatoria(dut):
    """6000 ciclos al azar (semilla 2) sobre 64 direcciones, para que haya muchas coincidencias."""
    await reinicia(dut)
    rng = random.Random(2)
    base = [(1, k, rng.randrange(1 << W), 0, 0) for k in range(64)]
    hecho = await ejecuta(dut, base)
    ent = [(int(rng.random() < 0.5), rng.randrange(64), rng.randrange(1 << W),
            int(rng.random() < 0.7), rng.randrange(64)) for _ in range(6000)]
    await ejecuta(dut, ent, hecho)


@cocotb.test()
async def arranque(dut):
    """Traza del diagrama de tiempos: tres escrituras y su lectura."""
    t = Traza(dut, ["rst", "we", "waddr", "wdata", "re", "raddr", "rdata", "rval"], "02b-ram-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(24))
    await reinicia(dut, reloj=False)
    # cada orden dura dos ciclos para que el diagrama rotule sus valores
    ent = [(1, 1, 0xA1, 0, 0)] * 2 + [(1, 2, 0xB2, 0, 0)] * 2 + [(0, 3, 0xC3, 1, 1)] * 2
    ent += [(1, 3, 0xC3, 1, 2)] * 2 + [(0, 0, 0, 1, 3)] * 2 + [(1, 3, 0xD4, 1, 3)]
    ent += [(0, 0, 0, 1, 3)] * 2
    ent += [(0, 0, 0, 0, 0)] * 3
    await ejecuta(dut, ent)
    await captura
    t.guarda()
