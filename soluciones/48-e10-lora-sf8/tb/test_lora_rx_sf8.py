"""Banco del ejercicio 43.10: SF = 8, bit a bit con el modelo de 48b."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

SF, M = modelo.SF, 1 << modelo.SF


async def ejecuta(dut, xr, xi, huecos, semilla):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(semilla)
    n_sim = len(xr) // M
    xr, xi = list(xr) + [0] * 3 * M, list(xi) + [0] * 3 * M
    dut.rst.value = 1
    dut.ent_val.value = 0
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
    return sims, picos


@cocotb.test()
async def ruido(dut):
    """Diez símbolos con SNR de −8 dB por muestra (semilla 4310): igual que el modelo y sin errores."""
    rng = random.Random(4310)
    s = [rng.randrange(M) for _ in range(10)]
    xr, xi = modelo.L.con_ruido(s, -8.0, 4310, sf=SF)
    sims, picos = await ejecuta(dut, xr, xi, 0.1, 4310)
    assert (sims, picos) == tuple(map(list, modelo.L.demodula(xr, xi, sf=SF)))
    assert sims == s
