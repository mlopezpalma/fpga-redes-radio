"""Banco cocotb del NCO: compara cada muestra con el modelo de Python."""
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, fcw, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, fcw, n=3000, reloj=True):
    await arranca(dut, fcw, reloj)
    s_ref, c_ref = modelo.nco(fcw, n)
    # tras soltar el reset, la salida k (k ≥ 0) aparece LATENCIA ciclos después
    for _ in range(modelo.LATENCIA - 1):
        await RisingEdge(dut.clk)
    errores = 0
    for k in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        s, c = dut.seno.value.to_signed(), dut.coseno.value.to_signed()
        errores += (s != s_ref[k]) + (c != c_ref[k])
    assert errores == 0, f"{errores} muestras distintas del modelo"
    await RisingEdge(dut.clk)   # sale de la fase de solo lectura


@cocotb.test()
async def tono_lento(dut):
    await compara(dut, 0x0123_4567)


@cocotb.test()
async def tono_rapido(dut):
    await compara(dut, 0x3F00_0001)


@cocotb.test()
async def mitad_de_fs(dut):
    await compara(dut, 0x8000_0000, n=64)


@cocotb.test()
async def aleatoria(dut):
    """Ocho palabras de sintonía al azar (semilla 38), con reset entre ellas."""
    rng = random.Random(38)
    for k in range(8):
        await compara(dut, rng.randrange(1 << 32), n=500, reloj=(k == 0))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, fase y latencia de 4 ciclos."""
    t = Traza(dut, ["rst", "fcw", "fase", "seno:s", "coseno:s"], "43a-nco-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(40))
    await compara(dut, 0x0800_0000, n=30, reloj=False)
    await captura
    t.guarda()
