"""Banco cocotb de 30b-pdm: el banco hace de micrófono y compara cada muestra PCM con el modelo, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def corre(dut, bits, traza=None):
    """Da un bit PDM por periodo de pdm_clk (cambia tras su bajada, como el micrófono) y recoge la salida."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    if traza:
        cap = cocotb.start_soon(traza.captura(traza_ciclos))
    dut.rst.value = 1
    dut.pdm_dat.value = bits[0]
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    p, previo, ys = 0, 0, []
    esperadas = len(bits) // modelo.R
    while len(ys) < esperadas:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.y_val.value):
            ys.append(dut.y.value.to_signed())
        ck = int(dut.pdm_clk.value)
        bajada = previo and not ck
        previo = ck
        await FallingEdge(dut.clk)
        if bajada:
            p += 1
            dut.pdm_dat.value = bits[p] if p < len(bits) else 0
    if traza:
        await cap
    return ys


def compara(ys, bits):
    ref = modelo.pcm(bits)
    malos = sum(a != b for a, b in zip(ys, ref))
    assert len(ys) == len(ref) and malos == 0, f"{malos} de {len(ref)} muestras distintas del modelo"


@cocotb.test()
async def constantes(dut):
    """Unos, ceros y unos-ceros alternos: fondo de escala positivo, negativo y cero."""
    bits = [1] * 640 + [0] * 640 + [1, 0] * 320
    ys = await corre(dut, bits)
    compara(ys, bits)
    assert ys[8] == modelo.fondo_escala() and ys[18] == -modelo.fondo_escala() and ys[29] == 0


@cocotb.test()
async def tono(dut):
    """Un tono de 1/2048 de la tasa PDM (1,5 kHz con 3,072 MHz) a −6 dB, modulado en sigma-delta de 2.º orden."""
    bits = modelo.sigma_delta2(modelo.tono(64 * 64, 1, 0.5, 2048))
    compara(await corre(dut, bits), bits)


@cocotb.test()
async def aleatoria(dut):
    """Bits al azar (semilla 25): ruido blanco a la entrada del CIC."""
    rng = random.Random(25)
    bits = [rng.getrandbits(1) for _ in range(64 * 40)]
    compara(await corre(dut, bits), bits)


traza_ciclos = 2400


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: pdm_clk, el dato y la primera muestra PCM."""
    t = Traza(dut, ["rst", "pdm_clk", "pdm_dat", "x_val", "x:s", "y_val", "y:s"], "30b-pdm-arranque")
    bits = [1, 1, 0, 1] * 160
    await corre(dut, bits, traza=t)
    t.guarda()
