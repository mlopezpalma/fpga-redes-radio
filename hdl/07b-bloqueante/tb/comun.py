"""Funciones comunes de los bancos de 07b: excitar el registro y medir su retardo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def mide(dut, n=400, semilla=7, traza=None):
    """Mete n muestras al azar (semilla fija) y devuelve (x, y) ciclo a ciclo."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    t = Traza(dut, ["rst", "x", "y"], traza) if traza else None
    dut.rst.value = 1
    dut.x.value = 0
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.rst.value = 0
    rng = random.Random(semilla)
    xs, ys = [], []
    for k in range(n):
        x = (k + 1) if k < 12 else rng.randrange(256)   # al principio, 1, 2, 3… para leer la traza
        dut.x.value = x
        xs.append(x)
        await RisingEdge(dut.clk)
        await ReadOnly()
        ys.append(int(dut.y.value))
        if t and k < 16:
            t.muestra()
        await Timer(1, unit="ns")
    if t:
        t.guarda()
    return xs, ys


async def comprueba(dut, nombre, traza):
    xs, ys = await mide(dut, traza=traza)
    # ys[k] es la salida justo después del flanco que captura xs[k]: y = x[n-d] con d - 1
    d = modelo.retardo_medido(xs, [0] + ys[:-1])
    esperado = modelo.RETARDO[nombre]
    assert d == esperado, f"{nombre}: retardo {d}, el modelo dice {esperado}"
    ref = modelo.retarda(xs, esperado)
    assert [0] + ys[:-1] == ref, "alguna muestra no coincide con el modelo"
