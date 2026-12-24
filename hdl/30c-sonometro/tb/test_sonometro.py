"""Banco cocotb del sonómetro: compara cada nivel con el modelo, bit a bit, y con el dBFS exacto (física)."""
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


async def corre(dut, xs, huecos=0.0, rng=None, traza=None):
    """Envía xs con huecos al azar entre muestras y devuelve los niveles."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    cap = cocotb.start_soon(traza.captura(traza.ciclos)) if traza else None
    dut.rst.value = 1
    dut.x_val.value = 0
    dut.x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    sal, k = [], 0
    esperadas = len(xs) >> int(dut.K.value)
    while len(sal) < esperadas:
        if k < len(xs) and not (rng and rng.random() < huecos):
            dut.x.value, dut.x_val.value = xs[k], 1
            k += 1
        else:
            dut.x_val.value = 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.nivel_val.value):
            sal.append(dut.nivel.value.to_signed())
        await FallingEdge(dut.clk)
    if cap:
        await cap
    return sal


def compara(sal, xs, fisica=0.1):
    ref = modelo.niveles(xs)
    assert sal == ref, f"niveles {sal[:4]} frente al modelo {ref[:4]}"
    n = 1 << modelo.K
    for j, v in enumerate(sal):
        exacto = modelo.dbfs(xs[j * n:(j + 1) * n])
        if exacto > -100:
            assert abs(v / 16 - exacto) < fisica, f"ventana {j}: {v / 16} dB frente a {exacto:.3f} dB"


def seno(n, periodo, a):
    return [round(a * math.sin(2 * math.pi * k / periodo)) for k in range(n)]


@cocotb.test()
async def niveles_dirigidos(dut):
    """Seno de fondo de escala (0 dBFS), a −20 y −60 dB, silencio y el valor más negativo."""
    n = 1 << int(dut.K.value)
    xs = seno(n, 64, 32767) + seno(n, 64, 3277) + seno(n, 64, 33) + [0] * n + [-32768] * n
    compara(await corre(dut, xs), xs)


@cocotb.test()
async def aleatoria(dut):
    """Ocho ventanas de ruido de amplitud al azar (semilla 25), con un 30 % de ciclos sin muestra."""
    rng = random.Random(25)
    n = 1 << int(dut.K.value)
    xs = []
    for _ in range(8):
        a = int(32767 * 10 ** (-rng.uniform(0, 80) / 20))
        xs += [rng.randint(-a, a) for _ in range(n)]
    compara(await corre(dut, xs, huecos=0.3, rng=random.Random(26)), xs)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: la última muestra de una ventana y las cinco etapas."""
    t = Traza(dut, ["x_val", "v1", "v2", "suma", "v3", "e", "m", "v4", "lr:s", "nivel_val", "nivel:s"],
              "30c-sonometro-ventana")
    n = 1 << int(dut.K.value)
    t.ciclos = n + 20
    xs = seno(n, 64, 3277)
    compara(await corre(dut, xs, traza=t), xs)
    t.guarda()
