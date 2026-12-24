"""Funciones comunes de los bancos de 25a: reset, envío de muestras y comparación bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402,F401

W = 16
FS = 1 << (W - 1)


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def envia(dut, x):
    """Pone x[k] en cada flanco de bajada y lee y antes del flanco de subida que la consume."""
    y = []
    for xn in x:
        dut.x.value = int(xn)
        y.append(int(dut.y.value))
        await FallingEdge(dut.clk)
    return y


async def compara(dut, x, orden, reloj=True):
    await arranca(dut, reloj)
    y = await envia(dut, x)
    ref = modelo.sigma_delta(x, W=W, ORDEN=orden)
    malos = sum(a != b for a, b in zip(y, ref))
    assert malos == 0, f"{malos} bits distintos del modelo (orden {orden})"
    return y


def niveles():
    return [0, FS // 4, -FS // 3, int(0.9 * (FS - 1)), -int(0.9 * FS), 1, -1]


def aleatorias(n, semilla=20):
    rng = random.Random(semilla)
    lim = int(0.9 * FS)
    return [rng.randint(-lim, lim) for _ in range(n)]
