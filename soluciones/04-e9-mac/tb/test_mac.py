"""Banco de la solución 9: sumas de longitud al azar, bit a bit contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def corre(dut, sumas, rng):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val.value = dut.ult.value = dut.a.value = dut.b.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    salidas = []

    async def recoge():
        while len(salidas) < len(sumas):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                salidas.append((dut.y.value.to_signed(), bool(dut.desb.value)))

    tarea = cocotb.start_soon(recoge())
    for pares in sumas:
        for i, (a, b) in enumerate(pares):
            while rng.random() < 0.2:
                dut.val.value = 0
                await RisingEdge(dut.clk)
            dut.a.value, dut.b.value = a, b
            dut.val.value, dut.ult.value = 1, int(i == len(pares) - 1)
            await RisingEdge(dut.clk)
    dut.val.value = 0
    await tarea
    esperadas = [modelo.mac(p) for p in sumas]
    assert salidas == esperadas, [(s, e) for s, e in zip(salidas, esperadas) if s != e][:3]


@cocotb.test()
async def aleatoria(dut):
    """200 sumas de 1 a 256 productos (semilla 4), pequeños y a fondo de escala."""
    rng = random.Random(4)
    sumas = []
    for _ in range(200):
        n, m = rng.randint(1, 256), rng.choice([1 << 15, 1 << 11, 1 << 7])
        sumas.append([(rng.randrange(-m, m), rng.randrange(-m, m)) for _ in range(n)])
    await corre(dut, sumas, rng)


@cocotb.test()
async def saturacion(dut):
    """256 veces −1 · −1: el acumulador cabe gracias a la guarda y la salida satura."""
    await corre(dut, [[(-(1 << 15), -(1 << 15))] * 256, [(1 << 14, 1 << 14)] * 3], random.Random(4))
