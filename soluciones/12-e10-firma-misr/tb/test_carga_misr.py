"""Banco cocotb de 12-e10-firma-misr: cada ciclo, la firma y fin iguales que modelo.CargaMISR."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


def parametros(dut):
    """K, W, POLY y CICLOS del diseño simulado (GHDL no siempre deja leer los genéricos: valen los de por defecto)."""
    try:
        return int(dut.K.value), int(dut.W.value), int(dut.POLY.value), int(dut.CICLOS.value)
    except (AttributeError, TypeError, ValueError):
        return 4, len(dut.firma), 0xB400, 300


async def ciclos(dut, ref, resets):
    """Aplica una lista de valores de rst, uno por ciclo, y compara la firma y fin tras cada flanco."""
    errores = 0
    for r in resets:
        await FallingEdge(dut.clk)
        dut.rst.value = r
        firma, fin = ref.paso(r)
        await RisingEdge(dut.clk)
        await ReadOnly()
        errores += (dut.firma.value.to_unsigned() != firma) + (int(dut.fin.value) != fin)
    return errores


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    ref = modelo.CargaMISR(*parametros(dut))
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    return ref, await ciclos(dut, ref, [1] * 2)


@cocotb.test()
async def hasta_parar(dut):
    """Desde el reset hasta CICLOS y 20 ciclos más: la firma se queda fija y fin sube a la vez."""
    ref, e = await arranca(dut)
    n = ref.ciclos + 20
    e += await ciclos(dut, ref, [0] * n)
    assert ref.salidas()[1] == 1, "el modelo no ha llegado a fin"
    assert e == 0, f"{e} discrepancias con el modelo"


@cocotb.test()
async def reset_en_marcha(dut):
    """Un reset a mitad y otro tras parar: vuelve a la misma secuencia."""
    ref, e = await arranca(dut)
    e += await ciclos(dut, ref, [0] * 57 + [1] + [0] * (ref.ciclos + 5) + [1, 1] + [0] * 40)
    assert e == 0, f"{e} discrepancias con el modelo"


@cocotb.test()
async def aleatoria(dut):
    """3000 ciclos con resets al azar (semilla 12): ráfagas de 1 a 400 ciclos entre resets de 1 a 3 ciclos."""
    ref, e = await arranca(dut)
    rng = random.Random(12)
    seq = []
    while len(seq) < 3000:
        seq += [0] * rng.randint(1, 400) + [1] * rng.randint(1, 3)
    e += await ciclos(dut, ref, seq[:3000])
    assert e == 0, f"{e} discrepancias con el modelo"
