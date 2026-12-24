"""Banco cocotb de 44b: el RC y el comparador se simulan en Python (modelo.Bucle) alrededor del HDL;
cada salida del CIC se compara bit a bit con modelo.salida() de los bits que ha dado el biestable."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def bucle(dut, v_in, ciclos, reloj=True):
    """Cierra el bucle analógico durante «ciclos» flancos tras el reset; devuelve bits y salidas."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    bu = modelo.Bucle()
    dut.comp.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    bits, ys = [], []
    for n in range(ciclos):
        vi = v_in(n) if callable(v_in) else v_in
        dut.comp.value = bu.decide(vi)       # el comparador mira el RC antes del flanco
        await RisingEdge(dut.clk)
        await ReadOnly()
        b = int(dut.fb.value)                # el biestable ya ha decidido: la patilla lo lleva
        bits.append(b)
        if dut.y_val.value:
            ys.append(dut.y.value.to_signed())
        await FallingEdge(dut.clk)
        bu.avanza(b)                         # el RC se carga o se descarga un periodo
    ref = modelo.salida(bits)
    n = len(ys)
    assert n >= len(ref) - 1 and n > 0, (n, len(ref))
    malas = sum(a != b for a, b in zip(ys, ref[:n]))
    assert malas == 0, f"{malas} salidas distintas del modelo"
    return bits, ys


@cocotb.test()
async def continua(dut):
    """Tres tensiones fijas: la salida, pasada a voltios, debe acertar a menos de 2 mV de la tensión
    esperada (la entrada más el error del rizado asimétrico del RC, modelo.tension_esperada)."""
    for k, v in enumerate((0.6, 1.25, 2.4)):
        bits, ys = await bucle(dut, v, 30 * modelo.R, reloj=(k == 0))
        med = sum(ys[8:]) / len(ys[8:])
        assert abs(modelo.tension(med) - modelo.tension_esperada(v)) < 2e-3, (v, modelo.tension(med))


@cocotb.test()
async def seno_lento(dut):
    """Un seno de 1,2 ± 0,8 V con 40 muestras de salida por periodo."""
    per = 40 * modelo.R
    await bucle(dut, lambda n: 1.2 + 0.8 * math.sin(2 * math.pi * n / per), 3 * per)


@cocotb.test()
async def aleatoria(dut):
    """Escalones de tensión al azar (semilla 39) que cambian cada 1000 ciclos."""
    rng = random.Random(39)
    niveles = [rng.uniform(0.3, 3.0) for _ in range(12)]
    await bucle(dut, lambda n: niveles[n // 1000], 12000)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: comparador, patilla y copia sincronizada, ya en régimen
    (desde el ciclo 300, cuando el RC ha llegado a la tensión de entrada)."""
    t = Traza(dut, ["rst", "comp", "fb", "b2", "v2"], "44b-sd-lvds-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    async def tarde():
        for _ in range(300):
            await RisingEdge(dut.clk)
        await t.captura(40)

    captura = cocotb.start_soon(tarde())
    await bucle(dut, 1.25, 4 * modelo.R, reloj=False)
    await captura
    t.guarda()
