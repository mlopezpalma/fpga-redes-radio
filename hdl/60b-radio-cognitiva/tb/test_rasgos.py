"""Banco cocotb del bloque de rasgos de 60b: los ocho rasgos, bit a bit con modelo.rasgos()."""
import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge

import banda
import modelo

MASCARA = (1 << 18) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ini.value = 0
    dut.y_val.value = 0
    dut.y_i.value = 0
    dut.y_q.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def bloque(dut, yi, yq, periodo=32):
    """ini, una salida cada `periodo` ciclos y espera f_val; compara con el modelo."""
    dut.ini.value = 1
    await FallingEdge(dut.clk)
    dut.ini.value = 0
    await ClockCycles(dut.clk, 5, rising=False)
    listo = []

    async def mira():
        while True:
            await RisingEdge(dut.clk)
            if dut.f_val.value:
                listo.append(int(dut.f.value))
    mon = cocotb.start_soon(mira())
    for a, b in zip(yi, yq):
        dut.y_val.value = 1
        dut.y_i.value = a & MASCARA
        dut.y_q.value = b & MASCARA
        await FallingEdge(dut.clk)
        dut.y_val.value = 0
        await ClockCycles(dut.clk, periodo - 1, rising=False)
        if listo:
            break
    for _ in range(800):
        if listo:
            break
        await FallingEdge(dut.clk)
    mon.cancel()
    esperado = modelo.palabra(modelo.rasgos(yi, yq))
    assert listo, "no salen los rasgos"
    assert listo[0] == esperado, f"rasgos {listo[0]:016x}, el modelo da {esperado:016x}"
    return [(listo[0] >> (8 * k)) & 255 for k in range(8)]


@cocotb.test()
async def clases(dut):
    """Una señal de cada clase a 10 dB, por el DDC de 44a (modelo), y sus rasgos."""
    await arranca(dut)
    rng = np.random.default_rng(54)
    for clase in modelo.CLASES:
        x = banda.banda([(clase, 5, 10.0)], modelo.muestras_slot(), rng)
        yi, yq = modelo.DDC.ddc([int(v) for v in x], modelo.fcw(5))
        f = await bloque(dut, yi, yq)
        dut._log.info(f"{clase}: {f}")


@cocotb.test()
async def aleatoria(dut):
    """Salidas aleatorias de 18 bits (semilla 54): satura p' y c2' y llena las sumas."""
    await arranca(dut)
    rng = np.random.default_rng(540)
    n = modelo.DESC + modelo.LB + 4
    for escala in (1 << 17, 1 << 10, 3):
        yi = rng.integers(-escala, escala, n).tolist()
        yq = rng.integers(-escala, escala, n).tolist()
        await bloque(dut, yi, yq)


@cocotb.test()
async def ceros(dut):
    """Entrada nula: todos los log₂ valen 0 y los rasgos salen de la saturación."""
    await arranca(dut)
    n = modelo.DESC + modelo.LB + 4
    await bloque(dut, [0] * n, [0] * n)
