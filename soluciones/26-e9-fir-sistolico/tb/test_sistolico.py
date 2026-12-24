"""Banco del ejercicio 21.9: el FIR sistólico contra el modelo de 26a, bit a bit, con huecos en la entrada."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_val.value, dut.x.value, dut.rst.value = 0, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, n, ys):
    while len(ys) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())


async def flujo(dut, xs, rng, hueco=0.0):
    """Manda xs y N + 2 ceros para vaciar la cadena; compara las len(xs) primeras salidas."""
    ys = []
    mon = cocotb.start_soon(recoge(dut, len(xs), ys))
    todo, i = xs + [0] * modelo.RETRASO, 0
    while i < len(todo):
        manda = rng.random() >= hueco
        dut.x_val.value = int(manda)
        dut.x.value = (todo[i] if manda else 0) & 0xFFFF
        i += manda
        await FallingEdge(dut.clk)
    dut.x_val.value = 0
    await mon
    ref = modelo.fir(xs)
    malas = [k for k in range(len(xs)) if ys[k] != ref[k]]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}"


@cocotb.test()
async def impulso(dut):
    await arranca(dut)
    await flujo(dut, [32767] + [0] * 30, random.Random(0))


@cocotb.test()
async def escalones(dut):
    await arranca(dut)
    await flujo(dut, [32767] * 40 + [-32768] * 40, random.Random(1))


@cocotb.test()
async def aleatoria(dut):
    """2000 muestras al azar (semilla 219) con un 30 % de huecos."""
    await arranca(dut)
    rng = random.Random(219)
    await flujo(dut, [rng.randrange(-32768, 32768) for _ in range(2000)], rng, hueco=0.3)
