"""Banco cocotb del FIR de 26a: compara cada salida válida con modelo.fir(), bit a bit."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

MASCARA = (1 << modelo.WX) - 1


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_val.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, n, ys, ciclos):
    """Guarda cada y con y_val alto y el ciclo en que sale."""
    c = 0
    while len(ys) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        c += 1
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())
            ciclos.append(c)


async def flujo(dut, xs, rng=None, hueco=0.0):
    """Manda xs, cambiando las entradas en el flanco de bajada, con huecos de probabilidad hueco."""
    rng = rng or random.Random(0)
    ys, salida = [], []
    mon = cocotb.start_soon(recoge(dut, len(xs), ys, salida))
    entrada, c, i = [], 0, 0
    while i < len(xs):
        manda = rng.random() >= hueco
        dut.x_val.value = int(manda)
        dut.x.value = (xs[i] if manda else 0) & MASCARA
        if manda:
            entrada.append(c)
            i += 1
        await FallingEdge(dut.clk)
        c += 1
    dut.x_val.value = 0
    await mon
    await FallingEdge(dut.clk)
    return ys, entrada, salida


def compara(ys, xs):
    ref = modelo.fir(xs)
    assert len(ys) == len(xs), f"salen {len(ys)} muestras de {len(xs)}"
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}"


@cocotb.test()
async def impulso(dut):
    """Un impulso de 2^15 − 1 devuelve los coeficientes redondeados, y la latencia es constante."""
    await arranca(dut)
    xs = [32767] + [0] * (modelo.N + 4)
    ys, ent, sal = await flujo(dut, xs)
    compara(ys, xs)
    lat = {s - e for e, s in zip(ent, sal)}
    assert lat == {modelo.LATENCIA}, f"latencia {lat}"


@cocotb.test()
async def peor_caso(dut):
    """La entrada que lleva la suma a la cota L1: si WA no bastara, la vuelta daría otra salida."""
    await arranca(dut)
    pc = modelo.peor_caso()
    xs = pc + [-v - 1 for v in pc] + pc
    ys, _, _ = await flujo(dut, xs)
    compara(ys, xs)


@cocotb.test()
async def tonos(dut):
    """Un tono en la banda de paso pasa y uno en la eliminada se queda en el ruido de redondeo."""
    await arranca(dut)
    for f, minimo, maximo in ((0.05, 25000, 32767), (0.3, 0, 2)):
        xs = [round(30000 * math.sin(2 * math.pi * f * n)) for n in range(400)]
        ys, _, _ = await flujo(dut, xs)
        compara(ys, xs)
        pico = max(abs(v) for v in ys[100:])
        assert minimo <= pico <= maximo, f"f = {f}: pico {pico}"
        await arranca(dut, reloj=False)


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 21) con un 30 % de huecos en x_val."""
    await arranca(dut)
    rng = random.Random(21)
    xs = [rng.randrange(-32768, 32768) for _ in range(3000)]
    ys, _, _ = await flujo(dut, xs, rng, hueco=0.3)
    compara(ys, xs)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: un impulso con huecos en x_val."""
    t = Traza(dut, ["rst", "x_val", "x:s", "y_val", "y:s"], "26a-fir-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(45))
    await arranca(dut, reloj=False)
    xs = [32767] + [0] * 30
    ys, _, _ = await flujo(dut, xs, random.Random(5), hueco=0.15)
    compara(ys, xs)
    await captura
    t.guarda()
