"""Banco cocotb de led_respira (envoltorio N = 12, W = 4): compara cada ciclo con el modelo de Python."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N, W = modelo.N_PRUEBA, modelo.W_PRUEBA


async def reset(dut, ciclos=3):
    dut.rst.value = 1
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, n):
    """Tras soltar el reset, el flanco k deja en las salidas modelo.salidas()[k]."""
    ref = modelo.salidas(n)
    errores = 0
    for k in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        par, res = int(dut.led_parpadeo.value), int(dut.led_respira.value)
        errores += (par, res) != ref[k]
    await RisingEdge(dut.clk)
    return errores


@cocotb.test()
async def dos_vueltas(dut):
    """Dos vueltas completas del contador, 2·2^N ciclos, bit a bit."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await reset(dut)
    errores = await compara(dut, 2 << N)
    assert errores == 0, f"{errores} ciclos distintos del modelo"


@cocotb.test()
async def ciclo_de_trabajo(dut):
    """Física: en cada periodo de PWM el LED está encendido brillo/2^W del tiempo."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await reset(dut)
    malos = 0
    for periodo in range(1 << (N - W)):
        encendido = 0
        for _ in range(1 << W):
            await RisingEdge(dut.clk)
            await ReadOnly()
            encendido += int(dut.led_respira.value)
        b = modelo.brillo(periodo << W, N, W)
        malos += encendido != b
    assert malos == 0, f"{malos} periodos de PWM con un ciclo de trabajo distinto de brillo/2^W"


@cocotb.test()
async def aleatoria(dut):
    """Resets en instantes al azar (semilla 1): tras cada uno la secuencia vuelve a empezar igual."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(1)
    for _ in range(8):
        await reset(dut, rng.randrange(1, 5))
        errores = await compara(dut, rng.randrange(1, 3 << N))
        assert errores == 0, f"{errores} ciclos distintos del modelo"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset y primeros periodos de PWM."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    t = Traza(dut.u, ["rst", "cuenta", "brillo", "led_parpadeo", "led_respira"], "01a-contador-led-arranque")
    captura = cocotb.start_soon(t.captura(4400))
    await reset(dut)
    await compara(dut, 4400)
    await captura
    t.guarda()
