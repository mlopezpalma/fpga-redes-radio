"""Banco del CIC con otros parámetros (R = 5, N = 3, M = 2, 12 → 14 bits): R·M no es potencia de dos."""
import random

import cocotb
import modelo
from test_cic import arranca, compara, flujo

P5 = {"r": 5, "n": 3, "m": 2, "win": 12, "wout": 14}


@cocotb.test()
async def aleatoria_r5(dut):
    """3000 muestras al azar (semilla 24) con huecos, y los dos extremos de la escala."""
    await arranca(dut)
    rng = random.Random(24)
    xs = [rng.randrange(-2048, 2048) for _ in range(3000)] + [2047] * 60 + [-2048] * 60
    ys, _, _ = await flujo(dut, xs, P5, rng=rng, hueco=0.3)
    compara(ys, xs, P5)
    assert modelo.bits(5, 3, 2, 12) == 12 + 3 * 4


@cocotb.test()
async def ganancia_r5(dut):
    """Con R·M = 10 la ganancia es 10³/2¹² y la continua no sale igual: lo dice el texto."""
    await arranca(dut)
    xs = [2000] * 200
    ys, _, _ = await flujo(dut, xs, P5)
    compara(ys, xs, P5)
    esperado = 2000 * 10 ** 3 * 2 ** 14 // 2 ** (12 + 12)
    assert ys[-1] == esperado, f"sale {ys[-1]}, esperado {esperado}"
