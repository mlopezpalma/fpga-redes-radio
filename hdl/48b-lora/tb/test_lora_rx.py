"""Banco cocotb del demodulador LoRa: bit a bit con modelo.demodula, con ruido y huecos."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

M = 1 << modelo.SF


async def ejecuta(dut, xr, xi, huecos=0.0, semilla=0):
    """Mete las muestras (más tres símbolos de ceros para vaciar la FFT) y recoge los símbolos."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(semilla)
    n_sim = len(xr) // M
    xr = list(xr) + [0] * (3 * M)
    xi = list(xi) + [0] * (3 * M)
    dut.rst.value = 1
    dut.ent_val.value = 0
    dut.ent_re.value = 0
    dut.ent_im.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    sims, picos = [], []
    while xr and len(sims) < n_sim:
        await FallingEdge(dut.clk)
        if int(dut.sim_val.value):
            sims.append(int(dut.sim.value))
            picos.append(int(dut.pico.value))
        if rng.random() >= huecos:
            dut.ent_val.value = 1
            dut.ent_re.value = int(xr.pop(0))
            dut.ent_im.value = int(xi.pop(0))
        else:
            dut.ent_val.value = 0
    assert len(sims) == n_sim, f"solo {len(sims)} de {n_sim} símbolos"
    return sims, picos


async def compara(dut, simbolos, snr_db, semilla, huecos=0.0):
    xr, xi = modelo.con_ruido(simbolos, snr_db, semilla)
    sims, picos = await ejecuta(dut, xr, xi, huecos, semilla)
    s_ref, p_ref = modelo.demodula(xr, xi)
    assert sims == s_ref, "símbolos distintos del modelo"
    assert picos == p_ref, "picos distintos del modelo"
    return sims


@cocotb.test()
async def sin_ruido(dut):
    """Los cuatro símbolos de los bordes y su vuelta exacta."""
    s = [0, 1, M // 2, M - 1]
    c, q = modelo.chirp(s)
    xr, xi = (c * 12000) // 32767, (q * 12000) // 32767
    sims, picos = await ejecuta(dut, xr, xi)
    assert sims == s and sims == modelo.demodula(xr, xi)[0]


@cocotb.test()
async def ruido_menos_5_db(dut):
    """Física: con SNR de −5 dB por muestra (bajo el ruido) no falla ningún símbolo."""
    rng = random.Random(43)
    s = [rng.randrange(M) for _ in range(16)]
    assert await compara(dut, s, -5.0, 43, huecos=0.1) == s


@cocotb.test()
async def aleatoria(dut):
    """Dieciséis símbolos con SNR de −12 dB (semilla 4343): igual que el modelo, acierte o no."""
    rng = random.Random(4343)
    s = [rng.randrange(M) for _ in range(16)]
    await compara(dut, s, -12.0, 4343, huecos=0.2)
