"""Banco cocotb del FIR polifásico de 29b: compara cada salida válida con modelo.poli(), bit a bit."""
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
    c = 0
    while len(ys) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        c += 1
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())
            ciclos.append(c)


async def flujo(dut, xs, rng=None, hueco=0.0):
    rng = rng or random.Random(0)
    ys, salida = [], []
    mon = cocotb.start_soon(recoge(dut, len(xs) // modelo.D, ys, salida))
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
    ref = modelo.poli(xs)
    assert ref == modelo.poli_por_fases(xs), "el modelo directo y el de subfiltros no coinciden"
    assert len(ys) == len(ref), f"salen {len(ys)} muestras de {len(ref)}"
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}"


@cocotb.test()
async def impulsos(dut):
    """Un impulso en cada fase del bloque saca los coeficientes de esa fase; la latencia es constante."""
    for fase in range(modelo.D):
        await arranca(dut, reloj=(fase == 0))
        xs = [0] * fase + [32767] + [0] * (modelo.N + 2 * modelo.D - fase - 1)
        ys, ent, sal = await flujo(dut, xs)
        compara(ys, xs)
        ultimas = [ent[m * modelo.D + modelo.D - 1] for m in range(len(sal))]
        lat = {s - e for e, s in zip(ultimas, sal)}
        assert lat == {modelo.LATENCIA}, f"latencia {lat}"


@cocotb.test()
async def peor_caso(dut):
    """La entrada que lleva la suma a la cota L1, en las dos alineaciones del bloque."""
    await arranca(dut)
    hi, lo = (1 << (modelo.WX - 1)) - 1, -(1 << (modelo.WX - 1))
    pc = [lo if v < 0 else hi for v in reversed(modelo.COEF)]
    xs = pc + [0] + pc + [-v - 1 for v in pc] + [0]
    ys, _, _ = await flujo(dut, xs)
    compara(ys, xs)


@cocotb.test()
async def tonos(dut):
    """Un tono en la banda de paso sale con la ganancia de la compensación; uno que se plegaría se atenúa."""
    await arranca(dut)
    for f, minimo, maximo in ((0.05, 29000, 32767), (0.35, 0, 120)):
        xs = [round(30000 * math.sin(2 * math.pi * f * n)) for n in range(600)]
        ys, _, _ = await flujo(dut, xs)
        compara(ys, xs)
        pico = max(abs(v) for v in ys[modelo.K + 2:])
        assert minimo <= pico <= maximo, f"f = {f}: pico {pico}"
        await arranca(dut, reloj=False)


@cocotb.test()
async def aleatoria(dut):
    """4000 muestras al azar (semilla 24) con un 30 % de huecos en x_val."""
    await arranca(dut)
    rng = random.Random(24)
    xs = [rng.randrange(-32768, 32768) for _ in range(4000)]
    ys, _, _ = await flujo(dut, xs, rng, hueco=0.3)
    compara(ys, xs)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: un impulso con huecos; sale una muestra por cada dos."""
    t = Traza(dut, ["rst", "x_val", "x:s", "y_val", "y:s"], "29b-polifasico-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(40))
    await arranca(dut, reloj=False)
    xs = [0, 0, 0, 32767] + [0] * 26
    ys, _, _ = await flujo(dut, xs, random.Random(5), hueco=0.15)
    compara(ys, xs)
    await captura
    t.guarda()
