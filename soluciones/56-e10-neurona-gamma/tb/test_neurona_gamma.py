"""Banco de la neurona con γ de cualquier signo: contra el modelo y contra la BN real."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

TROZOS = 4                                  # n = 64 entradas


async def una(dut, xs, ws, umbral, neg):
    for k, (x, w) in enumerate(zip(xs, ws)):
        await FallingEdge(dut.clk)
        dut.ent_val.value, dut.pri.value, dut.ult.value = 1, int(k == 0), int(k == len(xs) - 1)
        dut.x.value, dut.w.value = x, w
        dut.umbral.value, dut.neg.value = umbral, neg
    await FallingEdge(dut.clk)
    dut.ent_val.value = 0
    await ReadOnly()
    assert int(dut.val_sal.value) == 1
    return int(dut.h.value), int(dut.cuenta.value)


@cocotb.test()
async def aleatoria(dut):
    """500 neuronas con BN al azar (semilla 50), la mitad con γ < 0."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.ent_val.value = 1, 0
    await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(50)
    n = modelo.N * TROZOS
    for _ in range(500):
        xs = [rng.getrandbits(modelo.N) for _ in range(TROZOS)]
        ws = [rng.getrandbits(modelo.N) for _ in range(TROZOS)]
        g = rng.choice([-1, 1]) * rng.uniform(0.2, 2.0)
        b, mu, sd = rng.uniform(-1, 1), rng.uniform(-8, 8), rng.uniform(2, 10)
        umbral, neg = modelo.umbral_bn(n, g, b, mu, sd)
        h, pc = await una(dut, xs, ws, umbral, neg)
        h_ref, pc_ref = modelo.neurona(xs, ws, umbral, neg)
        a = 2 * pc_ref - n
        h_bn = int(g * (a - mu) / sd + b >= 0)          # la BN y el signo, en coma flotante
        assert (h, pc) == (h_ref, pc_ref), (h, pc, h_ref, pc_ref)
        assert h == h_bn, f"umbral {umbral}, neg {neg}: h = {h} y la BN da {h_bn}"
