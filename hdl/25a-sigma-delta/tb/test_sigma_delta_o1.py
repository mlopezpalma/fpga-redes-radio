"""Banco cocotb de 25a con ORDEN = 1 (envoltorio sigma_delta_o1): bit a bit contra modelo.py."""
import cocotb
import numpy as np

import modelo
from comun import FS, aleatorias, compara, niveles

ORDEN = 1


@cocotb.test()
async def continua_o1(dut):
    primero = True
    for nivel in niveles():
        y = await compara(dut, [nivel] * 2000, ORDEN, reloj=primero)
        primero = False
        media = 2 * np.mean(y[200:]) - 1
        assert abs(media - nivel / FS) < 0.01, f"nivel {nivel}: densidad {media:.4f}"


@cocotb.test()
async def seno_o1(dut):
    await compara(dut, modelo.seno(4096, 0.8, 5), ORDEN)


@cocotb.test()
async def aleatoria_o1(dut):
    await compara(dut, aleatorias(5000, semilla=21), ORDEN)
