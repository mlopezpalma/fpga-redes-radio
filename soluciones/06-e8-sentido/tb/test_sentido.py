"""Banco del ejercicio 6.8: cada ciclo, los LED y el sentido iguales que modelo.Barrido."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


def parametros(dut):
    """N_LED, DIV y M del diseño simulado (GHDL no siempre deja leer los genéricos: valen los de por defecto)."""
    try:
        return int(dut.N_LED.value), int(dut.DIV.value), int(dut.M.value)
    except (AttributeError, TypeError, ValueError):
        return len(dut.led), 4, 3


async def ciclos(dut, ref, botones, rst=0):
    """Aplica una lista de valores del botón, uno por ciclo, y compara tras cada flanco."""
    errores = 0
    for b in botones:
        await FallingEdge(dut.clk)
        dut.boton.value = b
        dut.rst.value = rst
        led, pausa = ref.paso(b, rst)
        await RisingEdge(dut.clk)
        await ReadOnly()
        errores += (dut.led.value.to_unsigned() != led) + (int(dut.dir.value) != pausa)
    return errores


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    ref = modelo.Barrido(*parametros(dut))
    dut.boton.value = 0
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    errores = await ciclos(dut, ref, [0] * 3, rst=1)
    return ref, errores


@cocotb.test()
async def barrido_libre(dut):
    """Sin botón: dos idas y vueltas completas."""
    ref, e = await arranca(dut)
    n, div, _ = parametros(dut)
    e += await ciclos(dut, ref, [0] * (4 * n * div + 7))
    assert e == 0, f"{e} discrepancias con el modelo"


@cocotb.test()
async def rebote_corto_no_cuenta(dut):
    """Pulsos más cortos que 2^M ciclos no cambian el sentido; uno largo sí."""
    ref, e = await arranca(dut)
    _, div, m = parametros(dut)
    q = modelo.ciclos_rebote(m)
    for ancho in (1, 2, q - 1):
        e += await ciclos(dut, ref, [1] * ancho + [0] * (q + 4))
    assert ref.pulsos == 0, "un rebote corto ha contado como pulsación"
    e += await ciclos(dut, ref, [1] * (q + 4) + [0] * (q + 4 + 3 * div))
    assert ref.pulsos == 1, "la pulsación larga no ha contado"
    assert e == 0, f"{e} discrepancias con el modelo"


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos con un botón que rebota al azar (semilla 6): ráfagas de 1 a 3·2^M ciclos."""
    ref, e = await arranca(dut)
    _, _, m = parametros(dut)
    rng = random.Random(6)
    seq, b = [], 0
    while len(seq) < 5000:
        seq += [b] * rng.randint(1, 3 * modelo.ciclos_rebote(m))
        b ^= 1
    e += await ciclos(dut, ref, seq[:5000])
    assert e == 0, f"{e} discrepancias con el modelo"
