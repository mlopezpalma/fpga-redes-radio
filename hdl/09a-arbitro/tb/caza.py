"""Caza de mutantes (no es parte del banco): pruebas aleatorias cortas hasta el primer fallo.
Lo lanza formal/ejecuta.py con CAZA_SEMILLA, CAZA_T (ciclos por prueba), CAZA_MAX y CAZA_SALIDA."""
import json
import os
import random

import cocotb
from cocotb.clock import Clock

from comprobador import Comprobador


@cocotb.test()
async def caza(dut):
    rng = random.Random(int(os.environ["CAZA_SEMILLA"]))
    T, maximo = int(os.environ["CAZA_T"]), int(os.environ["CAZA_MAX"])
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = Comprobador(dut)
    encontrado, motivo = None, ""
    for prueba in range(1, maximo + 1):
        try:
            await m.flanco(0, rst=1)
            for _ in range(T):
                await m.flanco(rng.getrandbits(4))
        except AssertionError as e:
            encontrado, motivo = prueba, str(e)
            break
    with open(os.environ["CAZA_SALIDA"], "w", encoding="utf-8") as f:
        json.dump({"pruebas": encontrado, "ciclos": m.ciclos, "motivo": motivo}, f, ensure_ascii=False)
