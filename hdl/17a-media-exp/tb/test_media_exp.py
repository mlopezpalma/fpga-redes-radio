"""Banco de 17a-media-exp: y_val e y, cada ciclo, bit a bit con modelo.py."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "herramientas"))
from traza import Traza  # noqa: E402

W = modelo.W
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.x_val.value, dut.x.value = 1, 0, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas, traza=None):
    """Una entrada (x_val, x) por ciclo; compara cada flanco con el modelo."""
    ref = modelo.media_exp(entradas)
    malas = []
    for k, (val, x) in enumerate(entradas):
        dut.x_val.value, dut.x.value = val, x & ((1 << W) - 1)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if traza:
            traza.muestra()
        y_ref, v_ref = ref[k]
        v = int(dut.y_val.value)
        if v != v_ref or (v and dut.y.value.to_signed() != y_ref):
            malas.append(k)
        await Timer(1, unit="ns")
    assert not malas, f"{len(malas)} ciclos distintos; el primero, el {malas[0]}"


@cocotb.test()
async def escalones(dut):
    """Escalones de +1000, −1000 y 0: la exponencial y la latencia."""
    await arranca(dut)
    t = Traza(dut, ["rst", "x_val", "x:s", "y:s", "y_val"],
              "17a-media-exp-escalon")
    ent = [(0, 0)] * 2 + [(1, 1000)] * 40 + [(1, -1000)] * 40
    try:
        await ejecuta(dut, ent + [(1, 0)] * 30, t)
    finally:
        t.guarda()          # también si falla: así se ve el error en la traza


@cocotb.test()
async def extremos(dut):
    """Fondo de escala: x·2^G − acc necesita W+G+1 bits."""
    await arranca(dut)
    ent = [(1, MAX)] * 200 + [(1, MIN)] * 300 + [(1, MAX)] * 50
    await ejecuta(dut, ent)


@cocotb.test()
async def huecos(dut):
    """Con x_val = 0 acc no se mueve, aunque x cambie."""
    await arranca(dut)
    rng = random.Random(17)
    ent = [(int(rng.random() < 0.5), rng.randint(MIN, MAX)) for _ in range(400)]
    await ejecuta(dut, ent)


@cocotb.test()
async def reset_en_marcha(dut):
    """Reset a mitad: acc vuelve a cero e y_val cae en el flanco siguiente."""
    await arranca(dut)
    await ejecuta(dut, [(1, 3000)] * 30)
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    await ReadOnly()
    assert int(dut.y_val.value) == 0, "y_val no cae con el reset"
    await Timer(1, unit="ns")
    dut.rst.value = 0
    await ejecuta(dut, [(1, -500)] * 40)


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos aleatorios (semilla fija), validez al 80 %."""
    await arranca(dut)
    rng = random.Random(1701)
    ent = [(int(rng.random() < 0.8), rng.randint(MIN, MAX)) for _ in range(5000)]
    await ejecuta(dut, ent)
