"""Banco cocotb del modulador QPSK de 46a: cada muestra de I y Q, bit a bit contra modelo.py."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.d.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def envia(dut, simbolos):
    """Pone el símbolo siguiente en d en cada flanco de bajada en que pide = 1."""
    k = 0
    while k < len(simbolos):
        await FallingEdge(dut.clk)
        if dut.pide.value == 1:
            dut.d.value = int(simbolos[k])
            k += 1


async def recoge(dut, n):
    i, q = [], []
    while len(i) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.iq_val.value == 1:
            i.append(dut.i.value.to_signed())
            q.append(dut.q.value.to_signed())
    await RisingEdge(dut.clk)
    return np.array(i), np.array(q)


async def compara(dut, simbolos, reloj=True):
    await arranca(dut, reloj)
    cocotb.start_soon(envia(dut, simbolos))
    i, q = await recoge(dut, modelo.L * len(simbolos))
    ri, rq = modelo.modula(simbolos)
    errores = int(np.sum(i != ri) + np.sum(q != rq))
    assert errores == 0, f"{errores} muestras distintas del modelo"
    return i, q


@cocotb.test()
async def dirigida(dut):
    """Los cuatro símbolos en orden, repetidos: recorre los cuatro puntos de la constelación."""
    await compara(dut, [0, 1, 3, 2] * 12)


@cocotb.test()
async def aleatoria(dut):
    """2000 símbolos al azar (semilla 41)."""
    rng = random.Random(41)
    await compara(dut, [rng.randrange(4) for _ in range(2000)])


@cocotb.test()
async def fisica(dut):
    """Contra la física: la salida es la suma de pulsos RRC reales, a menos de 3 LSB."""
    rng = random.Random(4141)
    simbolos = [rng.randrange(4) for _ in range(400)]
    i, q = await compara(dut, simbolos)
    ai, aq = modelo.mapea(simbolos)
    h = modelo.rrc_tomas()
    esc = modelo.COEF[modelo.N // 2] / h[modelo.N // 2] / (1 << modelo.FRAC)
    for y, a in ((i, ai), (q, aq)):
        ideal = esc * np.convolve(modelo.rellena(a).astype(float), h)[:len(y)]
        peor = float(np.max(np.abs(y - ideal)))
        assert peor < 3, f"error frente al RRC ideal: {peor:.2f} LSB"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, pide, d y las primeras muestras."""
    t = Traza(dut, ["rst", "pide", "d", "iq_val", "i:s", "q:s"], "46a-mod-qpsk-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(48))
    await compara(dut, [0, 3, 1, 2, 0, 0, 3, 3, 1, 2], reloj=False)
    await captura
    t.guarda()
