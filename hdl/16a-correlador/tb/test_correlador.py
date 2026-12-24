"""Banco cocotb de 16a-correlador: compara cada bloque y el ciclo de «listo» con el modelo."""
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
    dut.val.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, xs, huecos=0.0, rng=None, reloj=True, extra=8):
    """Manda las muestras xs (con un hueco al azar en una fracción «huecos» de ciclos) y comprueba
    bit a bit cada suma y que «listo» sube LATENCIA ciclos después de la última muestra de su bloque."""
    await arranca(dut, reloj)
    esperadas = modelo.bloques(xs)
    ciclo, i, ultimos, vistas = 0, 0, [], []
    while i < len(xs) or ciclo < (ultimos[-1] if ultimos else 0) + modelo.LATENCIA + extra:
        manda = i < len(xs) and not (rng and rng.random() < huecos)
        dut.val.value = int(manda)
        dut.x.value = xs[i] if manda else 0
        if manda:
            if (i + 1) % modelo.N == 0:
                ultimos.append(ciclo)
            i += 1
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.listo.value):
            vistas.append((ciclo, dut.y.value.to_signed()))
        ciclo += 1
        await FallingEdge(dut.clk)
    assert [v for _, v in vistas] == esperadas, f"sumas {[v for _, v in vistas][:4]} frente a {esperadas[:4]}"
    # «listo» se ve tras el flanco LATENCIA − 1 ciclos después del de la última muestra
    assert [c for c, _ in vistas] == [u + modelo.LATENCIA - 1 for u in ultimos], "latencia distinta"
    return vistas


@cocotb.test()
async def patron(dut):
    """Entrada igual al patrón: cada bloque da la energía Σ c², el máximo."""
    c = modelo.coeficientes()
    v = await ejecuta(dut, c * 3)
    assert all(s == sum(a * a for a in c) for _, s in v)


@cocotb.test()
async def extremos(dut):
    """−128 y 127 en todos los ciclos: los productos extremos y el crecimiento de bits."""
    await ejecuta(dut, [-128] * modelo.N + [127] * modelo.N + [-128, 127] * (modelo.N // 2))


@cocotb.test()
async def ruido(dut):
    """El ruido del LFSR de la placa: sumas pequeñas frente a la energía del patrón."""
    await ejecuta(dut, modelo.lfsr8(8 * modelo.N))


@cocotb.test()
async def aleatoria(dut):
    """40 bloques de muestras al azar con semilla 16 y un 30 % de ciclos sin muestra."""
    rng = random.Random(16)
    xs = [rng.randrange(-128, 128) for _ in range(40 * modelo.N)]
    await ejecuta(dut, xs, huecos=0.3, rng=rng)


@cocotb.test()
async def traza(dut):
    """Traza para el diagrama de tiempos: final de un bloque con un hueco y el pulso «listo»."""
    t = Traza(dut, ["rst", "val", "x:s", "k", "p2:s", "y:s", "listo"], "16a-correlador")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(2 * modelo.N + 20))
    rng = random.Random(7)
    await ejecuta(dut, modelo.coeficientes() * 2, huecos=0.1, rng=rng, reloj=False)
    await captura
    t.guarda()
