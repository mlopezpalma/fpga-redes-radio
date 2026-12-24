"""Banco cocotb de 06a-barrido: cada ciclo, los LED y la pausa iguales que modelo.Barrido."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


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
        errores += (dut.led.value.to_unsigned() != led) + (int(dut.pausa.value) != pausa)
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
    """Pulsos más cortos que 2^M ciclos no pausan; uno largo sí, y otro largo reanuda."""
    ref, e = await arranca(dut)
    _, div, m = parametros(dut)
    q = modelo.ciclos_rebote(m)
    for ancho in (1, 2, q - 1):
        e += await ciclos(dut, ref, [1] * ancho + [0] * (q + 4))
    assert ref.pausa == 0, "un rebote corto ha pausado el modelo"
    e += await ciclos(dut, ref, [1] * (q + 4) + [0] * (q + 4 + 3 * div))
    assert ref.pausa == 1, "la pulsación larga no ha pausado el modelo"
    e += await ciclos(dut, ref, [1] * (q + 4) + [0] * (q + 4 + 3 * div))
    assert ref.pausa == 0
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


@cocotb.test()
async def traza_pulsacion(dut):
    """Traza para el diagrama de tiempos: un rebote, la pulsación aceptada y la pausa."""
    t = Traza(dut, ["rst", "boton", "s2", "estable", "cr", "pausa", "paso", "led"], "06a-barrido-pulsacion")
    captura = cocotb.start_soon(t.captura(48))
    ref, e = await arranca(dut)
    q = modelo.ciclos_rebote(parametros(dut)[2])
    e += await ciclos(dut, ref, [0] * 3 + [1, 0, 1] + [1] * (q + 3) + [0] * 40)
    await captura
    t.guarda()
    assert e == 0, f"{e} discrepancias con el modelo"
