"""Banco cocotb de la suma de ventana: compara cada suma con el modelo de Python.

No depende de la latencia: recoge las salidas cuando sal_val está alto y comprueba,
además, que salen exactamente modelo.latencia() ciclos después de su entrada.
"""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


def parametros(dut):
    """W, N y ARQ del diseño simulado (Icarus los ve; con GHDL, los valores por defecto)."""
    try:
        return int(dut.W.value), int(dut.N.value), int(dut.ARQ.value)
    except Exception:
        return 12, 8, 2


async def ejecuta(dut, entradas, reloj=True):
    """entradas: lista de (val, x) por ciclo. Devuelve [(ciclo, y)] de las salidas válidas
    y la lista de ciclos en que entró cada muestra."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = 0
    dut.x.value = 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    await Timer(1, unit="ns")   # las entradas cambian 1 ns después del flanco
    dut.rst.value = 0
    W, N, ARQ = parametros(dut)
    salidas, entradas_ciclo = [], []
    cola = list(entradas) + [(0, 0)] * (modelo.latencia(N, ARQ) + 2)
    for ciclo, (val, x) in enumerate(cola):
        dut.ent_val.value = val
        dut.x.value = x
        if val:
            entradas_ciclo.append(ciclo)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.sal_val.value):
            salidas.append((ciclo, dut.y.value.to_signed()))
        await Timer(1, unit="ns")
    return salidas, entradas_ciclo


async def compara(dut, entradas, reloj=True):
    W, N, ARQ = parametros(dut)
    salidas, ciclos = await ejecuta(dut, entradas, reloj)
    ref = modelo.suma_ventana([x for v, x in entradas if v], N)
    assert len(salidas) == len(ref), f"{len(salidas)} salidas, el modelo da {len(ref)}"
    malas = sum(y != r for (_, y), r in zip(salidas, ref))
    assert malas == 0, f"{malas} sumas distintas del modelo"
    # la salida de la muestra que entra en el ciclo c sale en el flanco c + latencia
    lat = [c_s - c_e + 1 for (c_s, _), c_e in zip(salidas, ciclos)]
    assert set(lat) == {modelo.latencia(N, ARQ)}, f"latencias {sorted(set(lat))}"


@cocotb.test()
async def escalon(dut):
    """Un escalón de amplitud 100: la suma sube 100 por muestra hasta N·100."""
    await compara(dut, [(1, 100)] * 20)


@cocotb.test()
async def extremos(dut):
    """Todas las muestras al mínimo y luego al máximo: la suma llega a ±N·2^(W-1) sin desbordar."""
    W, N, _ = parametros(dut)
    lo, hi = -(1 << (W - 1)), (1 << (W - 1)) - 1
    await compara(dut, [(1, lo)] * (2 * N) + [(1, hi)] * (2 * N))


@cocotb.test()
async def aleatoria(dut):
    """3000 ciclos con muestras al azar y un 30 % de ciclos sin muestra (semilla 7)."""
    W, N, _ = parametros(dut)
    rng = random.Random(7)
    ent = [(int(rng.random() < 0.7), rng.randrange(-(1 << (W - 1)), 1 << (W - 1)))
           for _ in range(3000)]
    await compara(dut, ent)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: un pulso y un escalón, una muestra cada dos ciclos."""
    t = Traza(dut, ["rst", "ent_val", "x:s", "sal_val", "y:s"], "07a-suma-ventana-arranque")
    captura = cocotb.start_soon(t.captura(36))
    ent = []
    for v in [50, 0, 0, 0] + [10] * 10:
        ent += [(1, v), (0, v)]
    await compara(dut, ent)
    await captura
    t.guarda()
