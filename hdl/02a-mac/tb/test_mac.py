"""Banco cocotb del MAC: compara acc y val con el modelo en cada ciclo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

A, B, ACC = 16, 16, 40   # WA, WB y WACC de fpga.yaml


async def reinicia(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.en.value, dut.clr.value, dut.a.value, dut.b.value = 0, 0, 0, 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas):
    """Presenta una entrada por ciclo y compara cada salida LATENCIA ciclos después."""
    ref = modelo.mac(entradas, ACC)
    errores = 0
    for k in range(len(entradas) + modelo.LATENCIA):
        if k < len(entradas):
            en, clr, a, b = entradas[k]
            dut.en.value, dut.clr.value, dut.a.value, dut.b.value = en, clr, a, b
        else:
            dut.en.value = 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        j = k - modelo.LATENCIA + 1
        if 0 <= j < len(entradas):
            acc, val = dut.acc.value.to_signed(), int(dut.val.value)
            errores += (acc, val) != ref[j]
        await Timer(1, unit="ns")   # sale de la fase de solo lectura
    assert errores == 0, f"{errores} ciclos distintos del modelo"


def aleatorio(rng, n, p_en=0.8, p_clr=0.05):
    lo_a, hi_a = -(1 << (A - 1)), (1 << (A - 1)) - 1
    lo_b, hi_b = -(1 << (B - 1)), (1 << (B - 1)) - 1
    return [(int(rng.random() < p_en), int(rng.random() < p_clr),
             rng.randint(lo_a, hi_a), rng.randint(lo_b, hi_b)) for _ in range(n)]


@cocotb.test()
async def producto_escalar(dut):
    """Dos productos escalares de 8 términos seguidos; el resultado es el exacto."""
    await reinicia(dut)
    x = [3, -7, 1200, -32768, 32767, 5, 0, -1]
    y = [-2, 9, 300, -32768, 32767, -5, 77, -1]
    ent = [(1, int(k == 0), a, b) for k, (a, b) in enumerate(zip(x, y))]
    ent += [(1, int(k == 0), b, a) for k, (a, b) in enumerate(zip(x[::-1], y))]
    await ejecuta(dut, ent)
    assert modelo.mac(ent, ACC)[7][0] == modelo.producto_escalar(x, y)


@cocotb.test()
async def extremos(dut):
    """El producto más grande, (−2¹⁵)² = 2³⁰, sumado 511 veces: es lo máximo que cabe en 40 bits."""
    await reinicia(dut)
    m = -(1 << (A - 1))
    ent = [(1, int(k == 0), m, m) for k in range(511)]
    await ejecuta(dut, ent)
    assert modelo.mac(ent, ACC)[-1][0] == 511 * m * m


@cocotb.test()
async def desborda(dut):
    """Con 512 productos máximos la suma vale 2³⁹ y el acumulador da la vuelta a −2³⁹, igual que el modelo."""
    await reinicia(dut)
    m = -(1 << (A - 1))
    ent = [(1, int(k == 0), m, m) for k in range(512)]
    await ejecuta(dut, ent)
    assert modelo.mac(ent, ACC)[-1][0] == -(1 << (ACC - 1))


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos al azar (semilla 2): 80 % con dato, 5 % empiezan suma nueva."""
    await reinicia(dut)
    await ejecuta(dut, aleatorio(random.Random(2), 5000))


@cocotb.test()
async def reset_en_marcha(dut):
    """Un reset a mitad de una suma pone a cero el acumulador y la validez."""
    await reinicia(dut)
    rng = random.Random(22)
    await ejecuta(dut, aleatorio(rng, 50))
    await reinicia(dut, reloj=False)
    await ejecuta(dut, aleatorio(rng, 50, p_clr=0))


@cocotb.test()
async def arranque(dut):
    """Traza del diagrama de tiempos: dos sumas de cuatro productos."""
    t = Traza(dut, ["rst", "en", "clr", "a:s", "b:s", "acc:s", "val"], "02a-mac-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(20 + 6))
    await reinicia(dut, reloj=False)
    parejas = [(1, 3, 2), (0, -1, 5), (0, 4, 4), (0, 2, -3), (1, 7, 1), (0, -2, 6)]
    # cada pareja dura dos ciclos (en solo en el primero) para que el diagrama rotule a y b
    ent = [e for c, a, b in parejas for e in ((1, c, a, b), (0, 0, a, b))]
    await ejecuta(dut, ent)
    await captura
    t.guarda()
