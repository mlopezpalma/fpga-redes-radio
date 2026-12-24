"""Banco cocotb del codificador TMDS: cada carácter se compara bit a bit con el
modelo (figura 3-5 de DVI 1.0) y cada dato se decodifica con la figura 3-6."""
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def corre(dut, entradas, traza=None):
    """Aplica (de, c, d) ciclo a ciclo tras el reset y compara las salidas."""
    if traza is None:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.de.value, dut.c.value, dut.d.value = 1, 0, 0, 0
    for _ in range(3):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    esperado, _ = modelo.secuencia(entradas)
    esperado = [modelo.control(0)] * modelo.LATENCIA + esperado
    errores = 0
    for k, q_ref in enumerate(esperado):
        de, c, d = entradas[k] if k < len(entradas) else (0, 0, 0)
        q = int(dut.q.value)
        errores += q != q_ref
        if k >= modelo.LATENCIA and entradas[k - modelo.LATENCIA][0]:
            assert modelo.decodifica(q) == ("d", entradas[k - modelo.LATENCIA][2])
        dut.de.value, dut.c.value, dut.d.value = de, c, d
        await FallingEdge(dut.clk)
    assert errores == 0, f"{errores} caracteres distintos del modelo"


@cocotb.test()
async def caracteres_de_control(dut):
    await corre(dut, [(0, c, 0x5A) for c in (0, 1, 2, 3, 2, 1, 0) for _ in range(3)])


@cocotb.test()
async def exhaustiva(dut):
    """Los 256 bytes desde cada una de las 9 disparidades alcanzables (-8 a 8)."""
    camino = {0: []}                      # entradas que llevan cnt de 0 a cada valor
    pendientes = [0]
    while pendientes:
        c0 = pendientes.pop(0)
        for d in range(256):
            _, c1 = modelo.codifica(1, 0, d, c0)
            if c1 not in camino:
                camino[c1] = camino[c0] + [d]
                pendientes.append(c1)
    assert sorted(camino) == list(range(-8, 9, 2))
    ent = []
    for cnt in sorted(camino):
        for d in range(256):
            ent += [(1, 0, x) for x in camino[cnt]] + [(1, 0, d), (0, 0, 0)]
    await corre(dut, ent)


@cocotb.test()
async def aleatoria(dut):
    """20 000 ciclos con semilla 27: ráfagas de datos y de control como en una línea."""
    rng = random.Random(27)
    ent = []
    while len(ent) < 20000:
        if rng.random() < 0.7:
            ent += [(1, 0, rng.randrange(256)) for _ in range(rng.randrange(1, 300))]
        else:
            c = rng.randrange(4)
            ent += [(0, c, rng.randrange(256)) for _ in range(rng.randrange(1, 20))]
    await corre(dut, ent)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: borrado con sincronismo y una rampa."""
    ent = [(0, 0, 0)] * 3 + [(0, 1, 0)] * 3 + [(0, 0, 0)] * 2
    ent += [(1, 0, 16 * k + 7) for k in range(12)] + [(0, 0, 0)] * 3
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        t = Traza(dut, ["rst", "de", "c", "d", "q", "cnt:s"], "32b-tmds-arranque")
        captura = cocotb.start_soon(t.captura(len(ent) + 6))
        await corre(dut, ent, traza=t)
        await captura
        t.guarda()
    else:
        await corre(dut, ent, traza=True)
