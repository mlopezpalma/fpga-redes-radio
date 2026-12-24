"""Banco de 58-e9-mac-sesgo: 58a con sesgo por canal, bit a bit contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

WA = modelo.anchura_acumulador()


async def arranca(dut, desp, relu):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value = dut.primero.value = dut.ultimo.value = 0
    dut.a.value = dut.w1.value = dut.w2.value = 0
    dut.sesgo1.value = dut.sesgo2.value = 0
    dut.desp.value, dut.relu.value = desp, relu
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, salidas, ciclos):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            salidas.append((dut.y1.value.to_signed(), dut.y2.value.to_signed(),
                            dut.acc1.value.to_signed(), dut.acc2.value.to_signed()))


async def compara(dut, escalares, desp, relu, rng=None, hueco=0.0):
    """escalares: (as, w1s, w2s, b1, b2). El sesgo se presenta con primero."""
    ciclos = sum(len(e[0]) for e in escalares) * (3 if hueco else 1) + 20
    salidas = []
    mon = cocotb.start_soon(recoge(dut, salidas, ciclos))
    for as_, w1s, w2s, b1, b2 in escalares:
        for k, tr in enumerate(zip(as_, w1s, w2s)):
            while rng is not None and rng.random() < hueco:
                dut.val.value = 0
                dut.sesgo1.value, dut.sesgo2.value = rng.randrange(1 << 20), rng.randrange(1 << 20)
                await RisingEdge(dut.clk)
            dut.val.value = 1
            dut.primero.value = int(k == 0)
            dut.ultimo.value = int(k == len(as_) - 1)
            dut.a.value, dut.w1.value, dut.w2.value = tr
            dut.sesgo1.value, dut.sesgo2.value = (b1, b2) if k == 0 else (-1, -1)
            await RisingEdge(dut.clk)
    dut.val.value = dut.primero.value = dut.ultimo.value = 0
    await mon
    ref = [modelo.mac_doble(*e[:3], desp, relu, e[3], e[4]) for e in escalares]
    assert salidas == ref, f"hardware {salidas[:4]}… frente a modelo {ref[:4]}…"
    await RisingEdge(dut.clk)


@cocotb.test()
async def dirigida(dut):
    """Sesgos a mano y productos escalares de 1 tramo seguidos (el sesgo debe viajar)."""
    await arranca(dut, 1, 0)
    esc = [([3, -2, 5], [1, 2, 3], [-4, 0, 1], 100, -100),     # 114 → 57; −107 → −53
           ([2], [3], [4], 1, 2), ([2], [3], [4], -7, 9), ([5], [5], [5], 0, 0)]
    await compara(dut, esc, 1, 0)


@cocotb.test()
async def aleatoria(dut):
    """Sesgos y longitudes al azar (semilla 529), huecos del 20 %, y extremos del acumulador."""
    rng = random.Random(529)
    await arranca(dut, 0, 0)
    lim = 1 << (WA - 2)
    for _ in range(3):
        d, relu = rng.randrange(0, 14), rng.randrange(2)
        dut.desp.value, dut.relu.value = d, relu
        await RisingEdge(dut.clk)
        esc = []
        for _ in range(10):
            n = rng.choice([1, 2, 7, 8, 15]) if rng.random() < 0.5 else rng.randrange(1, 600)
            esc.append(([rng.randrange(-128, 128) for _ in range(n)],
                        [rng.randrange(-128, 128) for _ in range(n)],
                        [rng.randrange(-128, 128) for _ in range(n)],
                        rng.randrange(-lim, lim), rng.randrange(-lim, lim)))
        await compara(dut, esc, d, relu, rng, 0.2)
    n = 1 << 10
    dut.desp.value, dut.relu.value = 0, 0
    await RisingEdge(dut.clk)
    await compara(dut, [([-128] * n, [-128] * n, [127] * n, lim - 1, -lim)], 0, 0)
