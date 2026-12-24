"""Banco del ejercicio 23.10: cada espectro acumulado, bit a bit con el modelo."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

N, L = 64, 2


def tramas(n, semilla, tono=None):
    rng = np.random.default_rng(semilla)
    out = []
    for _ in range(n):
        r = 30000 * np.sqrt(rng.random(N))
        a = 2 * np.pi * rng.random(N)
        xr, xi = np.floor(r * np.cos(a)).astype(np.int64), np.floor(r * np.sin(a)).astype(np.int64)
        if tono is not None:    # tono complejo débil enterrado en ruido más débil
            m = np.arange(N)
            xr = (xr // 8 + np.round(8000 * np.cos(2 * np.pi * tono * m / N))).astype(np.int64)
            xi = (xi // 8 + np.round(8000 * np.sin(2 * np.pi * tono * m / N))).astype(np.int64)
        out.append((xr, xi))
    return out


async def ejecuta(dut, trs, huecos, semilla):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_re.value = 0
    dut.ent_im.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    salidas = []

    async def monitor():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.sal_val.value == 1:
                salidas.append((int(dut.sal_k.value), int(dut.sal_pot.value)))

    cocotb.start_soon(monitor())
    vaciado = -(-modelo.latencia(N) // N) + 1
    muestras = [(int(a), int(b)) for xr, xi in trs for a, b in zip(xr, xi)] + [(0, 0)] * (vaciado * N)
    rng = random.Random(semilla)
    for a, b in muestras:
        while huecos and rng.random() < huecos:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_re.value = a
        dut.ent_im.value = b
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    for _ in range(8):
        await RisingEdge(dut.clk)
    ref = modelo.espectros(trs, N=N, L=L)
    errores = 0
    for g, esp in enumerate(ref):
        for k in range(N):
            kk, p = salidas[g * N + k]
            errores += (kk != k) + (p != int(esp[k]))
    assert errores == 0, f"{errores} discrepancias con el modelo"
    return ref


@cocotb.test()
async def ruido(dut):
    """Doce tramas de ruido (tres grupos de cuatro, semilla 2310) con un 20 % de huecos."""
    await ejecuta(dut, tramas(12, 2310), 0.2, 2310)


@cocotb.test()
async def tono(dut):
    """Un tono en el bin 9 sobre ruido: el máximo del espectro acumulado está en el 9."""
    ref = await ejecuta(dut, tramas(8, 2311, tono=9), 0.0, 2311)
    assert int(np.argmax(ref[0])) == 9
