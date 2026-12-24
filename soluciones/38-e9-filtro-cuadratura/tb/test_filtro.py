"""Banco del ejercicio 33.9: el decodificador con filtro, bit a bit contra el modelo."""
import math
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

N = 32


def encoder(th):
    f = (th / (2 * math.pi) * N) % 1.0
    return int(f < 0.5), int(0.25 <= f < 0.75)


async def corre(dut, ab, m):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for k, (a, b) in enumerate(ab):
        rst = int(k < 2)
        await FallingEdge(dut.clk)
        dut.a.value, dut.b.value, dut.rst.value = a, b, rst
        await RisingEdge(dut.clk)
        ref = m.paso(a, b, rst)
        await ReadOnly()
        hw = (dut.pos.value.to_signed(), int(dut.err.value))
        assert hw == ref, f"ciclo {k}: HDL {hw}, modelo {ref}"
    return hw


@cocotb.test()
async def ruido(dut):
    """Física: con pulsos de ruido de 1 a 3 ciclos sobre A y B, la posición final es la del encoder sin ruido."""
    rng = random.Random(339)
    w = 2 * math.pi / N / 60          # una línea cada 60 ciclos
    ab, th = [], 0.0
    for k in range(12000):
        th += w
        a, b = encoder(th)
        ab.append([a, b])
    for _ in range(150):              # pulsos cortos, lejos de los flancos verdaderos
        k, ch, n = rng.randrange(100, 11900), rng.randrange(2), rng.randrange(1, 4)
        if len({tuple(x) for x in ab[k - 5:k + n + 5]}) == 1:
            for j in range(n):
                ab[k + j][ch] ^= 1
    pos, err = await corre(dut, [tuple(x) for x in ab], modelo.Filtro())
    ideal = math.floor(th / (2 * math.pi) * 4 * N)
    assert abs(pos - ideal) <= 1 and err == 0, (pos, ideal, err)


@cocotb.test()
async def aleatoria(dut):
    """Semilla 33: entradas A y B al azar con tramos de longitud aleatoria."""
    rng = random.Random(33)
    ab = []
    while len(ab) < 8000:
        ab += [(rng.randrange(2), rng.randrange(2))] * rng.randrange(1, 12)
    await corre(dut, ab, modelo.Filtro())
