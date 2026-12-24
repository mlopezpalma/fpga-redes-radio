"""Banco de 18.7 (saturación asimétrica): y y sat, cada ciclo, bit a bit con modelo.py."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

W, A = modelo.W, modelo.A
LIM, LIMN = modelo.MAXV, modelo.MINV
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.x_val.value, dut.resta.value, dut.x.value = 1, 0, 0, 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, entradas, traza=None):
    """Una entrada (rst, x_val, resta, x) por ciclo; compara cada flanco con el modelo."""
    ref = modelo.integrador(entradas)
    malas = []
    for k, (rst, val, resta, x) in enumerate(entradas):
        dut.rst.value, dut.x_val.value, dut.resta.value = rst, val, resta
        dut.x.value = x & ((1 << W) - 1)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if traza:
            traza.muestra()
        if dut.y.value.to_signed() != ref[k][0] or int(dut.sat.value) != ref[k][1]:
            malas.append(k)
        await Timer(1, unit="ns")
    assert not malas, (f"{len(malas)} ciclos distintos; el primero, el {malas[0]}: esperaba "
                       f"{ref[malas[0]]}, entrada {entradas[malas[0]]}")


@cocotb.test()
async def saturacion(dut):
    """Sube hasta +LIM, baja hasta −LIM restando y vuelve: los dos topes y sat."""
    await arranca(dut)
    ent = [(0, 1, 0, 30000)] * 22 + [(0, 0, 0, 5)] * 2 + [(0, 1, 1, 30000)] * 40 + [(0, 1, 1, -20000)] * 10
    await ejecuta(dut, ent)


@cocotb.test()
async def extremos(dut):
    """Casos límite de x: MIN y MAX sumando y restando; −MIN = 2^(W−1) no cabe en W bits."""
    await arranca(dut)
    ent = []
    for resta in (0, 1):
        for x in (MIN, MAX, 0, -1, 1):
            ent += [(0, 1, resta, x)] * 3
    ent += [(1, 0, 0, 0)] + [(0, 1, 1, MIN)] * 40 + [(0, 1, 0, MIN)] * 80
    await ejecuta(dut, ent)


@cocotb.test()
async def huecos_y_reset(dut):
    """Sin x_val y y sat no cambian aunque x y resta cambien; un reset a mitad los borra."""
    await arranca(dut)
    rng = random.Random(18)
    ent = [(int(k == 150), int(rng.random() < 0.5), rng.randint(0, 1), rng.randint(MIN, MAX)) for k in range(300)]
    await ejecuta(dut, ent)


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos aleatorios (semilla fija): x uniforme, resta al 50 %, validez al 80 %."""
    await arranca(dut)
    rng = random.Random(1801)
    ent = [(0, int(rng.random() < 0.8), rng.randint(0, 1), rng.randint(MIN, MAX)) for _ in range(5000)]
    await ejecuta(dut, ent)


@cocotb.test()
async def frontera(dut):
    """La suma cae justo en los dos topes: no satura (sat = 0); un paso más allá, sí."""
    await arranca(dut)
    resto = LIM - 16 * MAX                     # 16 sumas de MAX dejan y a «resto» del tope
    ent = [(0, 1, 0, MAX)] * 16 + [(0, 1, 0, resto)] + [(0, 1, 0, 0)] * 2
    resto_n = -LIMN - 16 * MAX                 # abajo el tope está un escalón más lejos
    ent += [(1, 0, 0, 0)] + [(0, 1, 1, MAX)] * 16 + [(0, 1, 1, resto_n)] + [(0, 1, 1, 0)] * 2
    ent += [(0, 1, 0, 1)] + [(0, 1, 1, 1)] * 2 + [(0, 1, 1, 1)]   # se separa del tope y lo pasa
    await ejecuta(dut, ent)
