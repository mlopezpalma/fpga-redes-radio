"""Banco cocotb del CIC de 29a: compara cada salida válida con modelo.cic(), bit a bit."""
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

P = {"r": modelo.R, "n": modelo.N, "m": modelo.M, "win": modelo.WIN, "wout": modelo.WOUT}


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


async def flujo(dut, xs, p=P, rng=None, hueco=0.0):
    """Manda xs (cambiando en el flanco de bajada) con huecos de probabilidad hueco; recoge las salidas.
    En un hueco x_val baja y x conserva la muestra siguiente: el CIC no debe contarla."""
    rng = rng or random.Random(0)
    ys, salida = [], []
    mon = cocotb.start_soon(recoge(dut, len(xs) // p["r"], ys, salida))
    entrada, c, i = [], 0, 0
    mascara = (1 << p["win"]) - 1
    while i < len(xs):
        manda = rng.random() >= hueco
        dut.x_val.value = int(manda)
        dut.x.value = xs[i] & mascara          # sin x_val, el dato se queda y no cuenta
        if manda:
            entrada.append(c)
            i += 1
        await FallingEdge(dut.clk)
        c += 1
    dut.x_val.value = 0
    await mon
    await FallingEdge(dut.clk)
    return ys, entrada, salida


def compara(ys, xs, p=P):
    ref = modelo.cic(xs, **p)
    assert len(ys) == len(ref), f"salen {len(ys)} muestras de {len(ref)}"
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}: {ys[malas[0]]} ≠ {ref[malas[0]]}"


@cocotb.test()
async def impulso(dut):
    """Un impulso da la respuesta del CIC diezmada, y la latencia es N + 2 flancos desde la R-ésima entrada."""
    await arranca(dut)
    xs = [32767] + [0] * (modelo.R * (modelo.N + 3) - 1)
    ys, ent, sal = await flujo(dut, xs)
    compara(ys, xs)
    ultimas = [ent[k * modelo.R + modelo.R - 1] for k in range(len(sal))]
    lat = {s - e for e, s in zip(ultimas, sal)}
    assert lat == {modelo.LATENCIA}, f"latencia {lat}"


@cocotb.test()
async def continua(dut):
    """Fondo de escala constante: la ganancia (R·M)^N se compensa exacta y sale la misma cifra, sin desbordar."""
    for v in (32767, -32768):
        await arranca(dut, reloj=(v == 32767))
        xs = [v] * (modelo.R * 12)
        ys, _, _ = await flujo(dut, xs)
        compara(ys, xs)
        assert ys[-1] == v, f"continua {v}: sale {ys[-1]}"


@cocotb.test()
async def tonos(dut):
    """Un tono en la banda de paso sale con la caída de la respuesta; uno en el primer cero desaparece."""
    await arranca(dut)
    for f in (0.25 / modelo.R, 1.0 / (modelo.R * modelo.M)):
        xs = [round(30000 * math.cos(2 * math.pi * f * n)) for n in range(modelo.R * 64)]
        ys, _, _ = await flujo(dut, xs)
        compara(ys, xs)
        pico = max(abs(v) for v in ys[modelo.N + 2:])
        esperado = 30000 * float(modelo.respuesta(f))
        assert abs(pico - esperado) <= 0.02 * 30000 + 2, f"f = {f}: pico {pico}, teoría {esperado:.0f}"
        await arranca(dut, reloj=False)


@cocotb.test()
async def aleatoria(dut):
    """4000 muestras al azar (semilla 24) con un 30 % de huecos en x_val."""
    await arranca(dut)
    rng = random.Random(24)
    xs = [rng.randrange(-32768, 32768) for _ in range(4000)]
    ys, _, _ = await flujo(dut, xs, rng=rng, hueco=0.3)
    compara(ys, xs)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: un escalón con huecos en x_val."""
    t = Traza(dut, ["rst", "x_val", "x:s", "y_val", "y:s"], "29a-cic-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(110))
    await arranca(dut, reloj=False)
    xs = [0] * 4 + [20000] * (modelo.R * 5 - 4)
    ys, _, _ = await flujo(dut, xs, rng=random.Random(5), hueco=0.15)
    compara(ys, xs)
    await captura
    t.guarda()
