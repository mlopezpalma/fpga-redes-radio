"""Banco de media2: imágenes de 26 × 26 × 4 y de 25 × 25 × 4 (dimensiones impares),
seguidas y con huecos al azar (semilla 49), bit a bit con modelo.media2()."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

C = 4


async def manda(dut, imgs, ancho, rng):
    for img in imgs:
        for y in range(img.shape[0]):
            for x in range(ancho):
                while rng.random() < 0.3:
                    dut.val_e.value = 0
                    await RisingEdge(dut.clk)
                dut.val_e.value = 1
                dut.sof_e.value = int(x == 0 and y == 0)
                dut.pix_e.value = sum(int(img[y, x, c]) << (8 * c) for c in range(C))
                await RisingEdge(dut.clk)
                dut.sof_e.value = 0
    dut.val_e.value = 0


async def recoge(dut, out, fin):
    while not fin["listo"]:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_s.value == 1:
            v = dut.pix_s.value.to_unsigned()
            out.append((int(dut.sof_s.value), [(v >> (8 * c)) & 0xFF for c in range(C)]))


async def prueba(dut, alto):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_e.value = 0
    dut.sof_e.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    rng = random.Random(49)
    imgs = [np.array([[[rng.randrange(256) for _ in range(C)] for _ in range(26)] for _ in range(alto)])
            for _ in range(3)]
    out, fin = [], {"listo": False}
    t = cocotb.start_soon(recoge(dut, out, fin))
    await manda(dut, imgs, 26, rng)
    for _ in range(10):
        await RisingEdge(dut.clk)
    fin["listo"] = True
    await t
    ref = []
    for img in imgs:
        r = modelo.media2(img).reshape(-1, C)
        ref += [(int(k == 0), list(map(int, v))) for k, v in enumerate(r)]
    assert out == ref, f"{sum(o != r for o, r in zip(out, ref))} salidas distintas de {len(ref)}"


@cocotb.test()
async def par(dut):
    await prueba(dut, 26)


@cocotb.test()
async def impar(dut):
    """25 líneas: la última se descarta."""
    await prueba(dut, 25)
