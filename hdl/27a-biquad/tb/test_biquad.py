"""Banco cocotb del biquad: compara cada salida (y, desb) con el modelo, bit a bit."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

W, C = modelo.DEFECTO["W"], modelo.DEFECTO["C"]
q = modelo.cuantifica


def pico(f0, g_db, Q, fs=48000.0):
    """Ecualizador de pico (Bristow-Johnson), normalizado a a0 = 1 y cuantificado."""
    A = 10 ** (g_db / 40)
    w = 2 * math.pi * f0 / fs
    al = math.sin(w) / (2 * Q)
    a0 = 1 + al / A
    c = [(1 + al * A) / a0, -2 * math.cos(w) / a0, (1 - al * A) / a0, -2 * math.cos(w) / a0, (1 - al / A) / a0]
    return tuple(q(v) for v in c)


def resonador(r, th):
    """Dos polos en r·e^(±jθ) y ceros en ±1, con ganancia (1 - r) para no saturar."""
    g = 1 - r
    return (q(g), 0, q(-g), q(-2 * r * math.cos(th)), q(r * r))


async def arranca(dut, coef, modo=0, sat=1, reloj=True, re=0):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_ent.value = 0
    dut.x.value = 0
    dut.b0.value, dut.b1.value, dut.b2.value, dut.a1.value, dut.a2.value = coef
    dut.modo.value, dut.sat.value, dut.re.value = modo, sat, re
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, xs, coef, modo=0, sat=1, rng=None, huecos=0.0, reloj=True, re=0):
    """Envía xs, una muestra por ciclo con huecos al azar, y compara cada salida con el modelo."""
    await arranca(dut, coef, modo, sat, reloj, re)
    esperadas = modelo.biquad(xs, coef, modo, sat, W, C, re=re)
    recibidas = []

    async def recoge():
        while len(recibidas) < len(xs):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append((dut.y.value.to_signed(), bool(dut.desb.value)))

    tarea = cocotb.start_soon(recoge())
    for x in xs:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.x.value = x
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    await RisingEdge(dut.clk)
    malas = [(k, r, e) for k, (r, e) in enumerate(zip(recibidas, esperadas)) if r != e]
    assert not malas, f"{len(malas)} salidas distintas del modelo; la primera: {malas[0]}"
    return recibidas


@cocotb.test()
async def impulso_ecualizador(dut):
    """Respuesta al impulso de un pico de +6 dB en 1 kHz (fs = 48 kHz) y de uno de -12 dB en 100 Hz."""
    imp = [16000] + [0] * 400
    await flujo(dut, imp, pico(1000, 6, 1.0))
    await flujo(dut, imp, pico(100, -12, 2.0), reloj=False)
    await flujo(dut, imp, pico(100, -12, 2.0), reloj=False, re=1)


@cocotb.test()
async def realimentacion_error(dut):
    """Ruido a la entrada del pico de 100 Hz, con y sin realimentación del error (semilla 22)."""
    rng = random.Random(22)
    xs = [rng.randrange(-4000, 4000) for _ in range(2000)]
    await flujo(dut, xs, pico(100, -12, 2.0), re=0)
    await flujo(dut, xs, pico(100, -12, 2.0), re=1, reloj=False)


@cocotb.test()
async def saturacion(dut):
    """Un escalón grande en un resonador: con sat = 1 se recorta; con sat = 0 da la vuelta."""
    coef = (q(0.5), q(0.5), 0, q(-2 * 0.98 * math.cos(0.05)), q(0.98 ** 2))
    esc = [30000] * 300
    r = await flujo(dut, esc, coef, sat=1)
    assert any(d for _, d in r), "el resonador debía desbordar"
    await flujo(dut, esc, coef, sat=0, reloj=False)


@cocotb.test()
async def ciclo_limite(dut):
    """Un impulso y ceros: redondeando queda un ciclo límite; truncando hacia cero se apaga."""
    coef = resonador(0.995, 0.3)
    xs = [20000] + [0] * 1500
    r0 = await flujo(dut, xs, coef, modo=0)
    r1 = await flujo(dut, xs, coef, modo=1, reloj=False)
    assert any(y for y, _ in r0[-50:]), "redondeando se esperaba un ciclo límite"
    assert not any(y for y, _ in r1[-50:]), "truncando hacia cero debía apagarse"


@cocotb.test()
async def aleatoria(dut):
    """Diez filtros estables al azar (semilla 22), entrada aleatoria, huecos; modo, sat y re al azar."""
    rng = random.Random(22)
    u = 1 << (C - 2)
    for k in range(10):
        while True:
            a1, a2 = rng.randrange(-2 * u, 2 * u), rng.randrange(-u, u)
            if modelo.estable(a1, a2):
                break
        bs = tuple(rng.randrange(-u // 4, u // 4) for _ in range(3))
        xs = [rng.randrange(-(1 << (W - 1)), 1 << (W - 1)) for _ in range(300)]
        await flujo(dut, xs, bs + (a1, a2), rng.randrange(2), rng.randrange(2), rng, 0.2, reloj=(k == 0),
                    re=rng.randrange(2))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, latencia de 3 ciclos y respuesta al impulso."""
    t = Traza(dut, ["rst", "val_ent", "x:s", "val_sal", "y:s"], "27a-biquad-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(40))
    await flujo(dut, [12000] + [0] * 30, resonador(0.9, 0.6), reloj=False)
    await captura
    t.guarda()
