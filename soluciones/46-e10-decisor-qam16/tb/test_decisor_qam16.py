"""Banco de la solución 41.10: el decisor 16-QAM, bit a bit contra modelo.py, y la cadena completa
16-QAM (modelo de la solución 41.9 → filtro adaptado de 46b → este decisor) sin ruido y con ruido."""
import importlib.util
from math import erfc, sqrt
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

RAIZ = Path(__file__).resolve().parents[3]


def _carga(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


QAM = _carga(RAIZ / "soluciones" / "46-e9-mod-qam16" / "modelo.py", "modelo_41e9")
DEM = _carga(RAIZ / "hdl" / "46b-demod-qpsk" / "modelo.py", "modelo_46b")
UMBRAL = 2 * DEM.Z1


async def decide(dut, zi, zq, umbral):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.z_val.value = 0
    dut.zi.value = dut.zq.value = 0
    dut.umbral.value = umbral
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0

    async def envia():
        for a, b in zip(zi, zq):
            await FallingEdge(dut.clk)
            dut.zi.value, dut.zq.value, dut.z_val.value = int(a), int(b), 1
        await FallingEdge(dut.clk)
        dut.z_val.value = 0

    cocotb.start_soon(envia())
    d = []
    while len(d) < len(zi):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.d_val.value == 1:
            d.append(int(dut.d.value))
    await RisingEdge(dut.clk)
    d = np.array(d)
    ref = modelo.decide(zi, zq, umbral)
    assert np.array_equal(d, ref), f"{int(np.sum(d != ref))} decisiones distintas del modelo"
    return d


@cocotb.test()
async def bordes(dut):
    """Los extremos y los valores alrededor del umbral y del cero."""
    v = [-32768, 32767, 0, -1, 1, UMBRAL - 1, UMBRAL, UMBRAL + 1, -UMBRAL + 1, -UMBRAL, -UMBRAL - 1]
    zi = [a for a in v for _ in v]
    zq = [b for _ in v for b in v]
    await decide(dut, zi, zq, UMBRAL)


@cocotb.test()
async def aleatoria(dut):
    """4000 pares al azar (semilla 41) con tres umbrales."""
    rng = np.random.default_rng(41)
    for u in (UMBRAL, 1000, 30000):
        z = rng.integers(-32768, 32768, (2, 1500))
        await decide(dut, z[0], z[1], u)


@cocotb.test()
async def cadena(dut):
    """16-QAM de extremo a extremo: sin ruido no hay errores; con Eb/N0 = 10 dB, BER cerca de la teoría."""
    rng = np.random.default_rng(4141)
    s = rng.integers(0, 16, 3006)
    i, q = QAM.modula(s)
    zi, zq, _ = DEM.demod(i, q)
    r = DEM.RETARDO
    d = await decide(dut, zi, zq, UMBRAL)
    assert np.array_equal(d[r:], s[:-r]), "16-QAM mal decidida sin ruido"
    # canal() supone |a|² = 2 y 2 bits por símbolo (Eb = Σg²); en 16-QAM, |a|² = 10 y 4 bits
    # (Eb = 2,5·Σg²): para 10 dB de verdad se le piden 10 − 10·log10(2,5) dB
    ri, rq = DEM.canal(i, q, 10 - 10 * np.log10(2.5), rng)
    zi, zq, _ = DEM.demod(ri, rq)
    d = await decide(dut, zi, zq, UMBRAL)
    x = d[r:] ^ s[:-r]
    ber = sum(int(np.sum((x >> b) & 1)) for b in range(4)) / (4 * len(x))
    teo = 0.75 * erfc(sqrt(0.4 * 10)) / 2        # (3/4)·Q(√(0,8·Eb/N0)) con Eb/N0 = 10
    assert 0.5 * teo < ber < 1.6 * teo, f"BER {ber:.5f} frente a {teo:.5f}"
