"""Banco cocotb del CORDIC: cada salida, bit a bit contra modelo.py."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "herramientas"))
from traza import Traza  # noqa: E402

W = modelo.W
MASCARA = (1 << W) - 1
AMPLITUD = (1 << (W - 1)) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_ent.value = 0
    dut.x_ent.value = dut.y_ent.value = dut.z_ent.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, huecos=0.0, rng=None):
    """Envía (x, y, z) una por ciclo, salvo huecos; recoge las salidas."""
    recibidas = []

    async def recoge():
        while len(recibidas) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append((dut.x_sal.value.to_signed(),
                                  dut.y_sal.value.to_signed(),
                                  dut.z_sal.value.to_signed()))

    tarea = cocotb.start_soon(recoge())
    for x, y, z in muestras:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.x_ent.value = x & MASCARA
        dut.y_ent.value = y & MASCARA
        dut.z_ent.value = z & MASCARA
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return recibidas


def compara(muestras, recibidas):
    esperadas = [modelo.cordic(x, y, z) for x, y, z in muestras]
    malas = [(m, r, e) for m, r, e in zip(muestras, recibidas, esperadas)
             if r != e]
    assert not malas, f"{len(malas)} distintas; la primera: {malas[0]}"


def angulo(grados):
    return round(grados / 360 * (1 << W)) & MASCARA


@cocotb.test()
async def angulos_notables(dut):
    """0°, ±30°, ±45°, ±90° y los bordes de la prerrotación; y = 0."""
    await arranca(dut)
    x0 = modelo.entrada_k()
    grados = [0, 30, -30, 45, -45, 60, 89.99, 90, -90, 90.01, 135, -135,
              179.99, 180]
    muestras = [(x0, 0, angulo(g)) for g in grados]
    recibidas = await flujo(dut, muestras)
    compara(muestras, recibidas)
    for g, (xs, ys, _) in zip(grados, recibidas):   # y la física: cos, sen
        z = 2 * math.pi * angulo(g) / (1 << W)
        assert abs(xs - AMPLITUD * math.cos(z)) <= 3, g
        assert abs(ys - AMPLITUD * math.sin(z)) <= 3, g


@cocotb.test()
async def barrido(dut):
    """Un ángulo de cada cuatro de toda la vuelta, uno por ciclo."""
    await arranca(dut)
    x0 = modelo.entrada_k()
    muestras = [(x0, 0, k) for k in range(0, 1 << W, 4)]
    compara(muestras, await flujo(dut, muestras))


@cocotb.test()
async def aleatoria(dut):
    """Vectores y ángulos al azar (semilla 38), con un 20 % de huecos."""
    await arranca(dut)
    rng = random.Random(38)
    lim = 1 << (W - 1)
    muestras = [(rng.randrange(-lim, lim), rng.randrange(-lim, lim),
                 rng.randrange(1 << W)) for _ in range(3000)]
    compara(muestras, await flujo(dut, muestras, huecos=0.2, rng=rng))


@cocotb.test()
async def latencia(dut):
    """La salida llega modelo.latencia() ciclos después; traza la figura."""
    await arranca(dut)
    t = Traza(dut, ["rst", "val_ent", "z_ent", "val_sal", "x_sal:s",
                    "y_sal:s"], "43b-cordic-latencia")
    captura = cocotb.start_soon(t.captura(36))
    for _ in range(2):
        await RisingEdge(dut.clk)
    x0 = modelo.entrada_k()
    muestras = [(x0, 0, angulo(g)) for g in (0, 30, 60, 90, 120, 150)]
    recibidas = await flujo(dut, muestras)
    compara(muestras, recibidas)
    await captura
    t.guarda()
    entra = t.datos["val_ent"].index(1)
    sale = t.datos["val_sal"].index(1)
    assert sale - entra == modelo.latencia(), f"latencia {sale - entra}"
