"""Banco común de 13b-axis para los tres modos: fuente y destino AXI-Stream al azar contra el modelo."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, g=256):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ganancia.value = g
    dut.s_axis_tvalid.value = 0
    dut.s_axis_tdata.value = 0
    dut.s_axis_tlast.value = 0
    dut.m_axis_tready.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, p, q, semilla, g=256):
    """Fuente con probabilidad p y destino con probabilidad q. Compara cada salida
    con el modelo, comprueba que la salida no cambia mientras espera (regla de
    AXI-Stream) y devuelve los ciclos empleados."""
    rng = random.Random(semilla)
    dut.ganancia.value = g
    esperado = [(modelo.ganancia(x, g), int(k % 8 == 7))
                for k, x in enumerate(muestras)]
    recibidos, i, pendiente, ciclos, parada = [], 0, False, 0, None
    while len(recibidos) < len(muestras):
        if not pendiente and i < len(muestras) and rng.random() < p:
            pendiente = True
            dut.s_axis_tdata.value = muestras[i]
            dut.s_axis_tlast.value = int(i % 8 == 7)
        dut.s_axis_tvalid.value = int(pendiente)
        listo = int(rng.random() < q)
        dut.m_axis_tready.value = listo
        await ReadOnly()
        mv = int(dut.m_axis_tvalid.value)
        salida = None
        if mv:
            salida = (dut.m_axis_tdata.value.to_signed(),
                      int(dut.m_axis_tlast.value))
        if parada is not None:          # esperaba: TVALID y el dato no se mueven
            assert mv and salida == parada, "cambió con TVALID y sin TREADY"
        parada = salida if (mv and not listo) else None
        if mv and listo:
            recibidos.append(salida)
        if pendiente and int(dut.s_axis_tready.value):
            pendiente = False
            i += 1
        await RisingEdge(dut.clk)
        ciclos += 1
    dut.s_axis_tvalid.value = 0
    dut.m_axis_tready.value = 0
    assert recibidos == esperado, "salida distinta del modelo"
    return ciclos


async def dirigida(dut):
    """Bordes de la saturación y de la ganancia, con flujo libre."""
    await arranca(dut)
    xs = [0, 1, -1, 32767, -32768, 12345, -12345, 256]
    for g in (256, 512, -256, 32767, -32768, 1, 0):
        await flujo(dut, xs, 1.0, 1.0, 1, g)


async def aleatoria(dut):
    """5000 muestras y ganancias al azar (semilla 13) con fuente y destino que se paran."""
    await arranca(dut)
    rng = random.Random(13)
    for _ in range(10):
        xs = [rng.randrange(-32768, 32768) for _ in range(500)]
        await flujo(dut, xs, rng.uniform(0.3, 1), rng.uniform(0.3, 1), rng.randrange(1000),
                    rng.randrange(-32768, 32768))


async def caudal(dut, modo):
    """Datos por ciclo medidos para una rejilla de p y q; se guardan en evidencia/13b-caudal.json."""
    await arranca(dut)
    rng = random.Random(130)
    res = {}
    for p, q in [(1.0, x / 10) for x in range(1, 11)] + [(x / 10, 1.0) for x in range(1, 10)] + \
            [(0.5, 0.5), (0.7, 0.7)]:
        n = 4000
        xs = [rng.randrange(-32768, 32768) for _ in range(n)]
        c = await flujo(dut, xs, p, q, rng.randrange(1000))
        res[f"{p}_{q}"] = n / c
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        arch = REPO / "evidencia" / "13b-caudal.json"
        todo = json.loads(arch.read_text()) if arch.exists() else {}
        todo[str(modo)] = res
        arch.write_text(json.dumps(todo, indent=1) + "\n")


async def ondas(dut, modo):
    """Traza para el diagrama de tiempos: fuente continua (1, 2, 3…) y destino que se para."""
    await arranca(dut)
    t = Traza(dut, ["s_axis_tvalid", "s_axis_tready", "s_axis_tdata:s", "m_axis_tvalid",
                    "m_axis_tready", "m_axis_tdata:s"], f"13b-axis-modo{modo}")
    listo = [1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1]
    captura = cocotb.start_soon(t.captura(len(listo)))
    x = 1
    for k, r in enumerate(listo):
        dut.s_axis_tvalid.value = int(k >= 1)
        dut.s_axis_tdata.value = x
        dut.m_axis_tready.value = r
        await ReadOnly()
        x += int(dut.s_axis_tready.value)
        await RisingEdge(dut.clk)
    await captura
    await RisingEdge(dut.clk)
    t.guarda()
