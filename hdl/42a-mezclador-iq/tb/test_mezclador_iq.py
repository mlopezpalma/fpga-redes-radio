"""Banco cocotb de 42a-mezclador-iq: cada (i, q), bit a bit contra modelo.py."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

W = modelo.W


async def compara(dut, x, fcw, reloj=True):
    """Reset, x[k] antes del flanco k + 1 y comparación desde la latencia."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    i_ref, q_ref = modelo.mezcla(x, fcw)
    dut.fcw.value = fcw
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    salidas = []
    for k in range(len(x) + modelo.LATENCIA):
        dut.x.value = x[k] if k < len(x) else 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k + 1 >= modelo.LATENCIA:
            salidas.append((dut.i.value.to_signed(), dut.q.value.to_signed()))
        await Timer(1, unit="ns")   # sale de la fase de solo lectura
    errores = sum((a, b) != (ri, rq) for (a, b), ri, rq in zip(salidas, i_ref, q_ref))
    assert errores == 0, f"{errores} de {len(x)} muestras distintas del modelo"


@cocotb.test()
async def dos_tonos(dut):
    """Un tono 1/64 por encima del oscilador y otro 1/64 por debajo: su imagen."""
    f0 = 0x1000_0000 / 2 ** 32          # 1/16 de la frecuencia de muestreo
    x = modelo.tonos(2048, [f0 + 1 / 64, f0 - 1 / 64], [1200, 600])
    await compara(dut, x, 0x1000_0000)


@cocotb.test()
async def continua(dut):
    """x constante: la salida es el propio oscilador escalado, e^(−jθ)."""
    await compara(dut, [2047] * 300, 0x0123_4567)


@cocotb.test()
async def extremos(dut):
    """Fondo de escala alternado: −2048·(−32 767) redondea a 2048, el bit de más."""
    x = [2047 if k % 2 else -2048 for k in range(512)]
    await compara(dut, x, 0x8000_0000)
    await compara(dut, [-2048] * 256, 0x4000_0000, reloj=False)


@cocotb.test()
async def aleatoria(dut):
    """Seis bloques de muestras y palabras de sintonía al azar (semilla 37)."""
    rng = random.Random(37)
    for k in range(6):
        x = [rng.randrange(-(1 << (W - 1)), 1 << (W - 1)) for _ in range(400)]
        await compara(dut, x, rng.randrange(1 << 32), reloj=(k == 0))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset, x, oscilador y salida 6 ciclos después."""
    t = Traza(dut, ["rst", "x:s", "coseno:s", "i:s", "q:s"], "42a-mezclador-iq-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(24))
    x = [0, 1000, 1000, -1000, -1000, 2000, 0, 0, 500, 500, -500, 0, 0, 0, 0, 0, 0, 0]
    await compara(dut, x, 0x2000_0000, reloj=False)
    await captura
    t.guarda()
