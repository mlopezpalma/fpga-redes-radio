"""Banco cocotb de 49b-rx-axis: cada palabra que sale hacia el DMA, bit a bit contra el modelo."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

LVDS = modelo.LVDS


async def ejecuta(dut, entradas, listo, reloj=True):
    """listo(k) da m_axis_tready en el ciclo k. Devuelve (palabras, tlast, desborde)."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 4, unit="ns").start())
    dut.modo2r.value = 0
    palabras, ultimos = [], []
    reset = [(0, 0, 0, 0)] * 3
    for k, e in enumerate(reset + entradas + [(0, 0, 0, 0)] * 20):
        dut.rst.value = int(k < len(reset))
        dut.d_r.value, dut.d_f.value, dut.fr_r.value, dut.fr_f.value = e
        dut.m_axis_tready.value = listo(k)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k > len(reset) and int(dut.m_axis_tvalid.value) and listo(k + 1):
            palabras.append(int(dut.m_axis_tdata.value))
            ultimos.append(len(palabras) - 1 if int(dut.m_axis_tlast.value) else None)
        await Timer(1, unit="ns")
    return palabras, [u for u in ultimos if u is not None], int(dut.desborde.value)


def tono(n, f, a=1800):
    return [(round(a * math.cos(2 * math.pi * f * k)), round(a * math.sin(2 * math.pi * f * k)), 0, 0)
            for k in range(n)]


@cocotb.test()
async def tono_sin_esperas(dut):
    """Un tono complejo de 1/64 de fs: salen todas las palabras del modelo y TLAST cada 256."""
    ms = tono(8 * 600, 1 / 64)
    ent = LVDS.bus(ms, 0, desfase=1, relleno=4)
    ref = modelo.palabras(ent)
    hw, ult, desb = await ejecuta(dut, ent, lambda k: 1)
    assert hw == ref, f"{len(hw)} palabras frente a {len(ref)}"
    assert desb == 0
    assert ult == [p for p in range(len(hw)) if p % modelo.PAQ == modelo.PAQ - 1]


@cocotb.test()
async def contrapresion(dut):
    """TREADY al azar (semilla 44): lo que sale es el modelo sin las perdidas, y el contador las cuenta."""
    rng = random.Random(44)
    patron = [rng.random() < 0.3 for _ in range(30000)]
    ms = LVDS.muestras_al_azar(8 * 300, semilla=4400)
    ent = LVDS.bus(ms, 0, desfase=0, relleno=2)
    ref = modelo.palabras(ent)
    hw, _, desb = await ejecuta(dut, ent, lambda k: int(patron[k % len(patron)]))
    it = iter(ref)
    assert all(any(w == r for r in it) for w in hw), "lo que sale no es una subsecuencia del modelo"
    assert len(hw) + desb == len(ref), f"{len(hw)} + {desb} frente a {len(ref)}"
    assert desb > 0


@cocotb.test()
async def aleatoria(dut):
    """Muestras al azar (semilla 44) con la trama medio ciclo desplazada."""
    ms = LVDS.muestras_al_azar(8 * 200, semilla=44)
    ent = LVDS.bus(ms, 0, desfase=1, relleno=3)
    ref = modelo.palabras(ent)
    hw, _, desb = await ejecuta(dut, ent, lambda k: 1)
    dif = [k for k, (a, b) in enumerate(zip(hw, ref)) if a != b]
    assert not dif, f"{len(dif)} distintas, primera {dif[0]}: {hw[dif[0]]:08x} frente a {ref[dif[0]]:08x}"
    assert len(hw) == len(ref) and desb == 0
