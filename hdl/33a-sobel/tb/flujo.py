"""Utilidades de los bancos de 33a: manda una imagen píxel a píxel y recoge la salida en flujo."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_e.value = 0
    dut.sof_e.value = 0
    dut.pix_e.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


def barrido(img):
    """(sof, píxel) de cada píxel de una imagen, en orden de barrido."""
    return [(int(y == 0 and x == 0), p) for y, fila in enumerate(img) for x, p in enumerate(fila)]


async def manda(dut, pixeles, rng=None, hueco=0.0):
    """Un píxel por ciclo; con rng, cada ciclo queda vacío (val_e = 0) con probabilidad «hueco»."""
    for sof, p in pixeles:
        while rng is not None and rng.random() < hueco:
            dut.val_e.value = 0
            dut.sof_e.value = 0
            await RisingEdge(dut.clk)
        dut.val_e.value = 1
        dut.sof_e.value = sof
        dut.pix_e.value = p
        await RisingEdge(dut.clk)
    dut.val_e.value = 0
    dut.sof_e.value = 0


async def recoge(dut, n, lee, limite=10_000_000):
    """Lee n salidas con val_s = 1; lee(dut) devuelve lo que se compara."""
    out = []
    for _ in range(limite):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_s.value == 1:
            out.append(lee(dut))
            if len(out) == n:
                break
    return out
