"""Banco cocotb del demodulador QPSK de 46b: cada decisión, bit a bit contra modelo.py.
La entrada es la salida del modelo de 46a con ruido gaussiano (semilla fija), redondeada a 16 bits."""
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut):
    dut.rst.value = 1
    dut.iq_val.value = 0
    dut.i.value = dut.q.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def envia(dut, i, q):
    for a, b in zip(i, q):
        await FallingEdge(dut.clk)
        dut.i.value, dut.q.value, dut.iq_val.value = int(a), int(b), 1
    await FallingEdge(dut.clk)
    dut.iq_val.value = 0


async def recoge(dut, n):
    zi, zq, d = [], [], []
    while len(d) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.d_val.value == 1:
            zi.append(dut.zi.value.to_signed())
            zq.append(dut.zq.value.to_signed())
            d.append(int(dut.d.value))
    await RisingEdge(dut.clk)
    return np.array(zi), np.array(zq), np.array(d)


async def compara(dut, simbolos, ebn0_db, semilla):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await arranca(dut)
    i, q = modelo.MOD.modula(simbolos)
    if ebn0_db is not None:
        i, q = modelo.canal(i, q, ebn0_db, np.random.default_rng(semilla))
    cocotb.start_soon(envia(dut, i, q))
    zi, zq, d = await recoge(dut, len(simbolos))
    ri, rq, rd = modelo.demod(i, q)
    errores = int(np.sum(zi != ri) + np.sum(zq != rq) + np.sum(d != rd))
    assert errores == 0, f"{errores} salidas distintas del modelo"
    return zi, zq, d


@cocotb.test()
async def sin_ruido(dut):
    """Sin ruido, cada símbolo vuelve tal cual, seis símbolos después, y la muestra vale ≈ ±Z1."""
    rng = np.random.default_rng(41)
    s = rng.integers(0, 4, 600)
    zi, zq, d = await compara(dut, s, None, 0)
    r = modelo.RETARDO
    assert np.array_equal(d[r:], s[:-r]), "símbolos mal decididos sin ruido"
    assert np.all(np.abs(np.abs(zi[r:]) - modelo.Z1) < modelo.Z1 // 50), "ISI mayor del 2 %"


@cocotb.test()
async def con_ruido(dut):
    """3000 símbolos al azar (semilla 41) con Eb/N0 = 2, 4 y 6 dB."""
    rng = np.random.default_rng(41)
    for k, eb in enumerate((2, 4, 6)):
        s = rng.integers(0, 4, 1000)
        await compara(dut, s, eb, 41 + k)


@cocotb.test()
async def tasa_de_error(dut):
    """Contra la física: con Eb/N0 = 4 dB la BER de 8000 bits está cerca de Q(√(2Eb/N0))."""
    from math import erfc, sqrt
    s = np.random.default_rng(4141).integers(0, 4, 4006)
    _, _, d = await compara(dut, s, 4.0, 4141)
    r = modelo.RETARDO
    ber = modelo.errores_de_bit(s[:-r], d[r:]) / (2 * (len(s) - r))
    teo = 0.5 * erfc(sqrt(10 ** 0.4))
    assert 0.6 * teo < ber < 1.4 * teo, f"BER {ber:.4f} frente a {teo:.4f}"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: muestras, filtro adaptado y decisiones."""
    t = Traza(dut, ["iq_val", "i:s", "yi:s", "d_val", "zi:s", "d"], "46b-demod-qpsk-arranque")
    captura = cocotb.start_soon(t.captura(60))
    s = np.array([0, 3, 1, 2, 0, 0, 3, 3, 1, 2, 0, 1, 2, 3, 0])
    await compara(dut, s, None, 0)
    await captura
    t.guarda()
