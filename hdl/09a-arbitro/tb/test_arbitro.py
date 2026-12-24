"""Banco cocotb del árbitro: modelo, aserciones de protocolo y cobertura."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock

from comprobador import Comprobador

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N = 4
EVIDENCIA = Path(__file__).resolve().parents[3] / "evidencia"


async def arranca(dut, traza=None, ciclos=0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(traza.captura(ciclos)) if traza else None
    m = Comprobador(dut, N)
    for _ in range(2):
        await m.flanco(0, rst=1)
    return m, captura


def guarda_cobertura(nombre, cob):
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    f = EVIDENCIA / "09a-cobertura.json"
    datos = json.loads(f.read_text()) if f.exists() else {}
    datos[nombre] = {"cruce": [c for _, c, _ in cob.historia],
                     "espera": [e for _, _, e in cob.historia],
                     "casillas_cruce": N << N, "casillas_espera": N * N,
                     "histograma_espera": cob.histograma}
    f.write_text(json.dumps(datos) + "\n", encoding="utf-8")


@cocotb.test()
async def dirigida(dut):
    """Todas a la vez (turno 0, 1, 2, 3, 0…), una sola, ninguna y un reset."""
    m, _ = await arranca(dut)
    vistos = [await m.flanco(0b1111) for _ in range(8)]
    assert vistos == [1, 2, 4, 8] * 2
    for r in (0b0100, 0b0100, 0, 0b1001, 0b1001, 0b1001):
        await m.flanco(r)
    await m.flanco(0b1111, rst=1)
    assert await m.flanco(0b1110) == 0b0010   # tras el reset, la prioridad es de 0


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos con cada petición activa la mitad del tiempo (semilla 9)."""
    rng = random.Random(9)
    m, _ = await arranca(dut)
    for _ in range(5000):
        await m.flanco(rng.getrandbits(N))
    guarda_cobertura("uniforme", m.cob)


@cocotb.test()
async def carga_alta(dut):
    """5000 ciclos con cada petición activa el 90 % del tiempo."""
    rng = random.Random(9)
    m, _ = await arranca(dut)
    for _ in range(5000):
        await m.flanco(sum((rng.random() < 0.9) << i for i in range(N)))
    guarda_cobertura("carga_alta", m.cob)
    assert len(m.cob.espera) == N * N, "faltan esperas por cubrir"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, turno y peticiones sueltas."""
    t = Traza(dut, ["rst", "req", "gnt"], "09a-arbitro-arranque")
    m, captura = await arranca(dut, t, 22)
    for r in (0b1111, 0b1111, 0b1111, 0b1111, 0b1010, 0b1010, 0b1010, 0, 0b0001,
              0b1001, 0b1001, 0b1101, 0b1101, 0b1101, 0, 0b0100, 0, 0, 0, 0):
        await m.flanco(r)
    await captura
    t.guarda()
