"""Banco cocotb del DDC de 44a: compara cada salida (I, Q) con modelo.ddc(), bit a bit."""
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

MASCARA = (1 << modelo.WX) - 1
XMAX = (1 << (modelo.WX - 1)) - 1


def tono(n, nu, amp, fase=0.0):
    """Coseno cuantificado a WX bits, de nu ciclos por muestra."""
    return [max(-XMAX - 1, min(XMAX, round(amp * math.cos(2 * math.pi * nu * k + fase))))
            for k in range(n)]


async def recoge(dut, n, yi, yq):
    while len(yi) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.y_val.value:
            yi.append(dut.y_i.value.to_signed())
            yq.append(dut.y_q.value.to_signed())


async def pasa(dut, xs, fcw, reloj=True):
    """Reset, manda xs (una por ciclo, en el flanco de bajada) y compara con el modelo."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    ri, rq = modelo.ddc(xs, fcw)
    yi, yq = [], []
    mon = cocotb.start_soon(recoge(dut, len(ri), yi, yq))
    dut.rst.value = 0
    for x in xs:
        dut.x.value = x & MASCARA
        await FallingEdge(dut.clk)
    dut.x.value = 0
    for _ in range(60):                 # vacía la cadena: CIC + FIR
        await FallingEdge(dut.clk)
    mon.cancel()
    n = min(len(yi), len(ri))
    malas = sum((a != b) + (c != d) for a, b, c, d in zip(yi, ri, yq, rq))
    assert n == len(ri), f"salen {len(yi)} muestras y el modelo da {len(ri)}"
    assert malas == 0, f"{malas} valores distintos del modelo"
    return yi, yq


@cocotb.test()
async def sintonia(dut):
    """Tono 0,01·fs por encima del NCO: debe salir un fasor que gira a +0,32 de la tasa de salida."""
    fs = 1.0
    f_nco = 0.21
    xs = tono(4096, f_nco + 0.01, 1800)
    yi, yq = await pasa(dut, xs, modelo.fcw_de(f_nco, fs))
    # física: tras el transitorio, |y| constante y fase que avanza 2π·0,01·D por muestra
    z = [complex(a, b) for a, b in zip(yi[20:], yq[20:])]
    paso = sum(math.remainder(math.atan2((z[k + 1] / z[k]).imag, (z[k + 1] / z[k]).real), 2 * math.pi)
               for k in range(len(z) - 1)) / (len(z) - 1)
    assert abs(paso / (2 * math.pi) - 0.01 * modelo.D) < 1e-3, paso


@cocotb.test()
async def frecuencia_negativa(dut):
    """FCW con signo: el NCO a -0,3·fs (zona par plegada) baja el tono de -0,3·fs + 0,004."""
    xs = tono(3072, 0.3 - 0.004, 2000, 0.7)        # coseno real: tiene ±0,296
    await pasa(dut, xs, modelo.fcw_de(-0.3, 1.0))


@cocotb.test()
async def fondo_de_escala(dut):
    """Entrada al límite del ADC (-2048 y 2047 alternados) con el NCO en f = 0 y en fs/2."""
    xs = [(-2048 if k % 2 else 2047) for k in range(2048)]
    await pasa(dut, xs, 0)
    await pasa(dut, xs, 1 << 31, reloj=False)


@cocotb.test()
async def aleatoria(dut):
    """Ruido uniforme y FCW al azar (semilla 39), con reset entre ellos."""
    rng = random.Random(39)
    for k in range(4):
        xs = [rng.randrange(-2048, 2048) for _ in range(1536)]
        await pasa(dut, xs, rng.randrange(1 << 32), reloj=(k == 0))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: mezclador, CIC y salida."""
    t = Traza(dut, ["rst", "x:s", "mi:s", "c_val", "ci:s", "f_val", "y_val", "y_i:s"], "44a-ddc-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(200))
    await pasa(dut, tono(400, 0.25 + 1 / 64, 1500), modelo.fcw_de(0.25, 1.0), reloj=False)
    await captura
    t.guarda()
