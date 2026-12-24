"""Banco de 25b con otros parámetros (K = 3, DIV = 4), que Icarus construye con fpga.yaml: parametros_prueba."""
import random

import cocotb

from comun import prueba


@cocotb.test()
async def aleatoria_div4(dut):
    rng = random.Random(21)
    pal = [rng.randrange(1 << 12) for _ in range(800)]
    otr = [int(rng.random() < 0.05) for _ in range(800)]
    await prueba(dut, pal, otr, 12, 3, 4)
