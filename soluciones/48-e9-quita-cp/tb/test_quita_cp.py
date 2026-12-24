"""Banco del ejercicio 43.9: la salida de 48a entra, cada bin sale bit a bit igual que el modelo."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

N = modelo.N


async def ejecuta(dut, re, im, huecos, semilla):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(semilla)
    n_sim = len(re) // (N + modelo.CP)
    re = list(re) + [0] * 4 * (N + modelo.CP)      # vaciado de la FFT
    im = list(im) + [0] * 4 * (N + modelo.CP)
    dut.rst.value = 1
    dut.ent_val.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    Yr, Yi = [], []
    while re and len(Yr) < n_sim * N:
        await FallingEdge(dut.clk)
        if int(dut.sal_val.value):
            Yr.append(dut.sal_re.value.to_signed())
            Yi.append(dut.sal_im.value.to_signed())
        if rng.random() >= huecos:
            dut.ent_val.value = 1
            dut.ent_re.value = int(re.pop(0))
            dut.ent_im.value = int(im.pop(0))
        else:
            dut.ent_val.value = 0
    return np.array(Yr).reshape(-1, N), np.array(Yi).reshape(-1, N)


@cocotb.test()
async def desde_48a(dut):
    """Ocho símbolos del modelo de 48a con un 15 % de huecos: bins iguales y datos recuperados."""
    rng = random.Random(439)
    datos = [rng.randrange(4) for _ in range(8 * len(modelo.OFDM.DATOS))]
    re, im = modelo.OFDM.ofdm(datos)
    Yr, Yi = await ejecuta(dut, re, im, 0.15, 439)
    ref = modelo.recibe(re, im)
    for s, (r, i) in enumerate(ref):
        assert np.array_equal(Yr[s], r) and np.array_equal(Yi[s], i), f"símbolo {s} distinto"
    dec = sum((modelo.decide(r, i) for r, i in zip(Yr, Yi)), [])
    assert dec == datos
