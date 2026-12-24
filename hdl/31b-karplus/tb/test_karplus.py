"""Banco cocotb de la cuerda de Karplus-Strong: cada muestra igual que el modelo, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

W, AW = 16, 10


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.pulsa.value = 0
    dut.d.value = 2
    dut.g.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    return modelo.Karplus(W, AW)


async def paso(dut, ref, d, g, pulsa=False, hueco=3):
    dut.d.value, dut.g.value, dut.pulsa.value, dut.val_ent.value = d, g, int(pulsa), 1
    await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    dut.pulsa.value = 0
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            break
    y = dut.y.value.to_signed()
    await RisingEdge(dut.clk)
    for _ in range(hueco - 3):
        await RisingEdge(dut.clk)
    return y, ref.muestra(d, g, pulsa)


@cocotb.test()
async def nota(dut):
    """d = 100 y g = 0,996: 3000 muestras iguales al modelo; el periodo medido es d - 1/2."""
    ref = await arranca(dut)
    ys = []
    for n in range(3000):
        y, r = await paso(dut, ref, 100, 65274, pulsa=(n == 0))
        assert y == r, f"muestra {n}: {y} != {r}"
        ys.append(y)
    v = np.array(ys[1000:], dtype=float)
    ac = [np.dot(v[:-k], v[k:]) for k in range(1, 300)]
    assert int(np.argmax(ac)) + 1 in (99, 100)                  # periodo de 99,5 muestras
    assert np.abs(v[-200:]).max() < np.abs(np.array(ys[100:300])).max()   # se apaga


@cocotb.test()
async def aleatoria(dut):
    """Seis notas al azar (semilla 26): d de 2 a 1023, g de 0,9 a 1, huecos de 3 a 6 ciclos."""
    ref = await arranca(dut)
    rng = random.Random(26)
    for k in range(6):
        d = rng.choice([2, 3, rng.randrange(2, 1 << AW), (1 << AW) - 1])
        g = rng.randrange(58982, 1 << 16)
        for n in range(700):
            y, r = await paso(dut, ref, d, g, pulsa=(n == 0), hueco=rng.randrange(3, 7))
            assert y == r, f"nota {k}, muestra {n}: {y} != {r} (d = {d}, g = {g})"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: pulsa con d = 4, una muestra cada 3 ciclos."""
    ref = await arranca(dut)
    t = Traza(dut, ["val_ent", "pulsa", "exc", "q:s", "val_sal", "y:s"], "31b-karplus-arranque")
    captura = cocotb.start_soon(t.captura(42))
    await RisingEdge(dut.clk)      # la primera muestra ya sale en la traza
    for n in range(13):
        y, r = await paso(dut, ref, 4, 60000, pulsa=(n == 0))
        assert y == r
    await captura
    t.guarda()
