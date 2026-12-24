"""Banco cocotb de 39a-clarke-park: cada (id, iq), bit a bit contra modelo.py."""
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


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_ent.value = 0
    dut.ia.value = dut.ib.value = dut.theta.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, huecos=0.0, rng=None):
    """Envía (ia, ib, theta) una por ciclo, salvo huecos; recoge (id, iq)."""
    recibidas = []

    async def recoge():
        while len(recibidas) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append((dut.id.value.to_signed(),
                                  dut.iq.value.to_signed()))

    tarea = cocotb.start_soon(recoge())
    for ia, ib, th in muestras:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.ia.value = ia & MASCARA
        dut.ib.value = ib & MASCARA
        dut.theta.value = th & MASCARA
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return recibidas


def compara(muestras, recibidas):
    esperadas = [modelo.clarke_park(*m) for m in muestras]
    malas = [(m, r, e) for m, r, e in zip(muestras, recibidas, esperadas)
             if r != e]
    assert not malas, f"{len(malas)} distintas; la primera: {malas[0]}"


def trifasica(amp, fase_i, theta):
    """ia, ib de un juego trifásico equilibrado adelantado fase_i respecto
    de theta (ángulo binario): Park debe dar id = amp·cos, iq = amp·sin."""
    t = 2 * math.pi * theta / (1 << W) + fase_i
    return (round(amp * math.cos(t)),
            round(amp * math.cos(t - 2 * math.pi / 3)))


@cocotb.test()
async def corrientes_equilibradas(dut):
    """Un juego trifásico que gira con el rotor: id e iq constantes."""
    await arranca(dut)
    amp, fase = 20000, math.radians(60)
    muestras = [(*trifasica(amp, fase, th), th) for th in range(0, 1 << W, 97)]
    recibidas = await flujo(dut, muestras)
    compara(muestras, recibidas)
    for d, q in recibidas:                     # y la física, a 4 LSB
        assert abs(d - amp * math.cos(fase)) <= 4, (d, q)
        assert abs(q - amp * math.sin(fase)) <= 4, (d, q)


@cocotb.test()
async def aleatoria(dut):
    """Corrientes físicas (|ia|, |ib|, |ic| < 2^15) y ángulos al azar,
    semilla 34, con un 20 % de huecos; y unas cuantas que saturan."""
    await arranca(dut)
    rng = random.Random(34)
    lim = 1 << (W - 1)
    muestras = []
    while len(muestras) < 3000:
        ia, ib = rng.randrange(-lim, lim), rng.randrange(-lim, lim)
        if -lim <= ia + ib < lim:
            muestras.append((ia, ib, rng.randrange(1 << W)))
    muestras += [(lim - 1, lim - 1, rng.randrange(1 << W)) for _ in range(20)]
    muestras += [(-lim, -lim, rng.randrange(1 << W)) for _ in range(20)]
    compara(muestras, await flujo(dut, muestras, huecos=0.2, rng=rng))


@cocotb.test()
async def latencia(dut):
    """Latencia modelo.latencia(); traza de un juego que gira deprisa."""
    await arranca(dut)
    t = Traza(dut, ["rst", "val_ent", "theta", "ia:s", "ib:s", "val_sal",
                    "id:s", "iq:s"], "39a-clarke-park-giro")
    captura = cocotb.start_soon(t.captura(70))
    for _ in range(2):
        await RisingEdge(dut.clk)
    paso = (1 << W) // 32                         # 32 muestras por vuelta
    muestras = [(*trifasica(24000, math.radians(30), k * paso), k * paso)
                for k in range(40)]
    recibidas = await flujo(dut, muestras)
    compara(muestras, recibidas)
    await captura
    t.guarda()
    entra = t.datos["val_ent"].index(1)
    sale = t.datos["val_sal"].index(1)
    assert sale - entra == modelo.latencia(), f"latencia {sale - entra}"
