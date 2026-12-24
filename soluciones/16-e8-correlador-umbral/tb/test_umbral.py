"""Banco de la solución 8: suma, det y ciclo de listo de cada bloque, contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def ejecuta(dut, xs, huecos=0.0, rng=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value, dut.x.value, dut.rst.value = 0, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    ciclo, i, ultimos, vistas = 0, 0, [], []
    while i < len(xs) or ciclo < (ultimos[-1] if ultimos else 0) + modelo.LATENCIA + 8:
        manda = i < len(xs) and not (rng and rng.random() < huecos)
        dut.val.value = int(manda)
        dut.x.value = xs[i] if manda else 0
        if manda:
            if (i + 1) % modelo.N == 0:
                ultimos.append(ciclo)
            i += 1
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.listo.value):
            vistas.append((ciclo, dut.y.value.to_signed(), int(dut.det.value)))
        ciclo += 1
        await FallingEdge(dut.clk)
    assert [(y, d) for _, y, d in vistas] == modelo.bloques(xs)
    assert [c for c, _, _ in vistas] == [u + modelo.LATENCIA - 1 for u in ultimos]


@cocotb.test()
async def patron_y_ruido(dut):
    """Patrón (det = 1), ruido del LFSR (det = 0) y patrón de nuevo."""
    c = modelo.coeficientes()
    await ejecuta(dut, c * 2 + modelo.lfsr8(4 * modelo.N) + c)


@cocotb.test()
async def aleatoria(dut):
    """Bloques al azar con semilla 16, mezclados con el patrón escalado, y huecos."""
    rng = random.Random(16)
    xs = []
    for _ in range(30):
        if rng.random() < 0.5:
            a = rng.choice([1, 1, 2])
            xs += [max(-128, min(127, v // a + rng.randrange(-20, 21))) for v in modelo.coeficientes()]
        else:
            xs += [rng.randrange(-128, 128) for _ in range(modelo.N)]
    await ejecuta(dut, xs, huecos=0.25, rng=rng)
