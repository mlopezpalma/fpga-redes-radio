"""Banco cocotb de 25a-sigma-delta (orden 2): bit a bit contra modelo.py."""
import cocotb
import numpy as np

import modelo
from comun import FS, Traza, aleatorias, arranca, compara, envia, niveles

ORDEN = 2


@cocotb.test()
async def continua(dut):
    """Siete niveles fijos; además, la densidad de unos debe dar el nivel (física, no solo el modelo)."""
    primero = True
    for nivel in niveles():
        y = await compara(dut, [nivel] * 2000, ORDEN, reloj=primero)
        primero = False
        media = 2 * np.mean(y[200:]) - 1
        assert abs(media - nivel / FS) < 0.01, f"nivel {nivel}: densidad {media:.4f}"


@cocotb.test()
async def seno(dut):
    await compara(dut, modelo.seno(4096, 0.8, 5), ORDEN)


@cocotb.test()
async def aleatoria(dut):
    """5000 muestras al azar entre ±0,9 del fondo de escala (semilla 20)."""
    await compara(dut, aleatorias(5000), ORDEN)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, entrada fija de FS/4 y los dos integradores."""
    t = Traza(dut, ["rst", "x:s", "w1:s", "w2:s", "y"], "25a-sigma-delta-arranque")
    await arranca(dut)
    cap = cocotb.start_soon(t.captura(40))
    y = await envia(dut, [FS // 4] * 38 + [0] * 4)
    assert y[:38] == modelo.sigma_delta([FS // 4] * 38, ORDEN=ORDEN)
    await cap
    t.guarda()
