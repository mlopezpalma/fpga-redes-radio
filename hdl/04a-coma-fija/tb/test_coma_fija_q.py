"""Banco de 04a con otro formato (Q6.12 · Q1.11 → Q6.6, K = 17) para comprobar los parámetros.
Icarus lo construye con esos parámetros (fpga.yaml: parametros_prueba); GHDL, con los de defecto."""
import random

import cocotb

from comun import aleatorias, arranca, flujo, formato


@cocotb.test()
async def aleatoria_otro_formato(dut):
    await arranca(dut)
    rng = random.Random(4)
    await flujo(dut, aleatorias(formato(dut), rng, 3000), rng, huecos=0.1)
