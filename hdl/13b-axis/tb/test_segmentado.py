"""Banco de 13b-axis con MODO = 1 (segmentado): ver comun.py."""
import cocotb

import comun

MODO = 1


@cocotb.test()
async def dirigida(dut):
    await comun.dirigida(dut)


@cocotb.test()
async def aleatoria(dut):
    await comun.aleatoria(dut)


@cocotb.test()
async def caudal(dut):
    await comun.caudal(dut, MODO)


@cocotb.test()
async def ondas(dut):
    await comun.ondas(dut, MODO)
