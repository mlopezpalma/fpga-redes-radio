"""Banco cocotb del PWM centrado: compara alto, bajo e inicio con el modelo en cada ciclo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await FallingEdge(dut.clk)
    dut.rst.value = 1
    dut.per.value, dut.ciclo.value, dut.tm.value = 10, 0, 1
    for _ in range(2):
        await RisingEdge(dut.clk)


async def compara(dut, entradas, m):
    """entradas: lista de (per, ciclo, tm) por ciclo; devuelve el número de diferencias y la salida."""
    errores, alto = 0, []
    for per, c, tm in entradas:
        await FallingEdge(dut.clk)
        dut.rst.value = 0
        dut.per.value, dut.ciclo.value, dut.tm.value = per, c, tm
        await RisingEdge(dut.clk)
        ref = m.paso(per, c, tm)
        await ReadOnly()
        hw = (int(dut.alto.value), int(dut.bajo.value), int(dut.inicio.value))
        errores += hw != ref
        alto.append(hw[0])
    return errores, alto


async def ciclo_fijo(dut, per, c, tm, periodos=4):
    await arranca(dut)
    m = modelo.PWM()
    m.paso(10, 0, 1, rst=1)
    err, alto = await compara(dut, [(per, c, tm)] * (2 * per * periodos + 2 * per), m)
    assert err == 0, f"{err} ciclos distintos del modelo"
    return alto


@cocotb.test()
async def ciclos_de_trabajo(dut):
    """D = c/per: el pulso alto dura 2c − max(tm, 1) ciclos de cada 2·per (física de la ecuación)."""
    per, tm = 50, 3
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for c in (0, 1, 10, 25, 49, 50):
        await arranca(dut, reloj=False)
        m = modelo.PWM()
        m.paso(10, 0, 1, rst=1)
        err, alto = await compara(dut, [(per, c, tm)] * (8 * per), m)
        assert err == 0, f"c = {c}: {err} ciclos distintos del modelo"
        ultimo = alto[-2 * per:]
        esperado = 2 * per if c == per else max(0, 2 * c - max(tm, 1))
        assert sum(ultimo) == esperado, f"c = {c}: {sum(ultimo)} ciclos altos, se esperaban {esperado}"


@cocotb.test()
async def nunca_a_la_vez(dut):
    """alto y bajo nunca valen 1 a la vez, ni al cambiar el ciclo de trabajo cada ciclo."""
    await arranca(dut)
    m = modelo.PWM()
    m.paso(10, 0, 1, rst=1)
    rng = random.Random(330)
    entradas = [(40, rng.randrange(41), 2) for _ in range(2000)]
    for per, c, tm in entradas:
        await FallingEdge(dut.clk)
        dut.rst.value = 0
        dut.per.value, dut.ciclo.value, dut.tm.value = per, c, tm
        await RisingEdge(dut.clk)
        ref = m.paso(per, c, tm)
        await ReadOnly()
        a, b = int(dut.alto.value), int(dut.bajo.value)
        assert (a, b, int(dut.inicio.value)) == ref
        assert not (a and b), "cortocircuito: alto y bajo a la vez"


@cocotb.test()
async def aleatoria(dut):
    """Semilla 33: periodo, ciclo y tiempo muerto al azar, cambiando cada pocos periodos."""
    await arranca(dut)
    m = modelo.PWM()
    m.paso(10, 0, 1, rst=1)
    rng = random.Random(33)
    entradas = []
    for _ in range(12):
        per = rng.randrange(2, 300)
        c = rng.randrange(per + 1)
        tm = rng.randrange(0, 8)
        entradas += [(per, c, tm)] * rng.randrange(2 * per, 6 * per)
    err, _ = await compara(dut, entradas, m)
    assert err == 0, f"{err} ciclos distintos del modelo"


@cocotb.test()
async def ondas(dut):
    """Traza para el diagrama de tiempos: per = 8, c = 3 y tiempo muerto de 2 ciclos."""
    await arranca(dut)
    t = Traza(dut, ["cnt", "c_act", "alto", "bajo", "inicio"], "38c-pwm-ondas")
    m = modelo.PWM()
    m.paso(10, 0, 1, rst=1)
    captura = cocotb.start_soon(t.captura(60))
    err, _ = await compara(dut, [(8, 3, 2)] * 60, m)
    await captura
    t.guarda()
    assert err == 0
