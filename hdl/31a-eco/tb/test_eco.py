"""Banco cocotb del eco: compara cada muestra con el modelo de Python, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

W, AW = 16, 12


# un solo modelo para todas las pruebas: la BRAM conserva lo escrito entre una prueba y otra
REF = modelo.Eco(16, 12)


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.x.value = 0
    dut.d.value = 1
    dut.g.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    REF.wp = 0             # el reset borra el puntero, no la memoria
    return REF


async def envia(dut, ref, x, d, g, hueco=3):
    """Una muestra: val_ent un ciclo y espera a val_sal; devuelve (hardware, modelo)."""
    dut.x.value, dut.d.value, dut.g.value, dut.val_ent.value = x, d, g, 1
    await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            break
    y = dut.y.value.to_signed()
    await RisingEdge(dut.clk)
    for _ in range(hueco - 3):
        await RisingEdge(dut.clk)
    return y, ref.muestra(x, d, g)


@cocotb.test()
async def impulso(dut):
    """Un impulso con d = 100 y g = 0,5: ecos cada 100 muestras, cada uno la mitad del anterior."""
    ref = await arranca(dut)
    ys = []
    for n in range(450):
        y, r = await envia(dut, ref, 16384 if n == 0 else 0, 100, modelo.q15(0.5))
        assert y == r, f"muestra {n}: {y} != {r}"
        ys.append(y)
    assert [ys[k * 100] for k in range(5)] == [16384, 8192, 4096, 2048, 1024]
    assert sum(abs(v) for k, v in enumerate(ys) if k % 100) == 0


@cocotb.test()
async def satura(dut):
    """g = 0,99 y un tono fuerte: la suma se sale y la salida satura sin dar la vuelta."""
    ref = await arranca(dut)
    vistos = set()
    for n in range(600):
        x = 20000 if (n // 20) % 2 else -20000
        y, r = await envia(dut, ref, x, 40, modelo.q15(0.99))
        assert y == r, f"muestra {n}: {y} != {r}"
        vistos.add(y)
    assert 32767 in vistos and -32768 in vistos


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 26), d y g cambiando cada 200 y huecos de 3 a 6 ciclos."""
    ref = await arranca(dut)
    rng = random.Random(26)
    for n in range(3000):
        if n % 200 == 0:
            d = rng.randrange(1, 1 << AW)
            g = rng.randrange(-(1 << (W - 1)), 1 << (W - 1))
        y, r = await envia(dut, ref, rng.randrange(-(1 << 14), 1 << 14), d, g, rng.randrange(3, 7))
        assert y == r, f"muestra {n}: {y} != {r} (d = {d}, g = {g})"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: d = 2, g = 0,5, una muestra cada 4 ciclos."""
    ref = await arranca(dut)
    t = Traza(dut, ["val_ent", "x:s", "wp", "q:s", "val_sal", "y:s"], "31a-eco-arranque")
    captura = cocotb.start_soon(t.captura(36))
    await RisingEdge(dut.clk)      # la primera muestra ya sale en la traza
    for n, x in enumerate([1000, 0, 0, 0, 0, 0, 0, 0]):
        y, r = await envia(dut, ref, x, 2, modelo.q15(0.5), hueco=4)
        assert y == r
    await captura
    t.guarda()
