"""Banco cocotb del NCO con dither: cada muestra contra el modelo, y el espectro."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


async def captura(dut, fcw, n, reloj=True):
    """Reset, y las n primeras salidas (seno, coseno) tras la latencia."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.fcw.value = fcw
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    for _ in range(modelo.LATENCIA - 1):
        await RisingEdge(dut.clk)
    s, c = [], []
    for _ in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        s.append(dut.seno.value.to_signed())
        c.append(dut.coseno.value.to_signed())
    await RisingEdge(dut.clk)
    return np.array(s), np.array(c)


@cocotb.test()
async def bit_a_bit(dut):
    fcw = 3893 << 16
    s, c = await captura(dut, fcw, 4000)
    s_ref, c_ref = modelo.nco(fcw, 4000)
    assert np.array_equal(s, s_ref) and np.array_equal(c, c_ref)


@cocotb.test()
async def aleatoria(dut):
    """Seis palabras de sintonía al azar (semilla 38)."""
    rng = random.Random(38)
    for k in range(6):
        fcw = rng.randrange(1 << 32)
        s, c = await captura(dut, fcw, 600, reloj=(k == 0))
        s_ref, c_ref = modelo.nco(fcw, 600)
        assert np.array_equal(s, s_ref), f"seno, fcw {fcw:#x}"
        assert np.array_equal(c, c_ref), f"coseno, fcw {fcw:#x}"


@cocotb.test()
async def sin_espurios(dut):
    """En 2^14 muestras simuladas, el peor espurio queda 15 dB bajo -6,02·P dBc."""
    n, fcw = 1 << 14, 3893 << 18
    s, c = await captura(dut, fcw, n)
    x = (c + 1j * s) / 32767
    esp = np.abs(np.fft.fft(x)) / n
    k0 = int(np.argmax(esp))
    db = 20 * np.log10(esp / esp[k0] + 1e-20)
    db[k0] = -400
    assert db.max() < -6.02 * 12 - 15, f"peor espurio {db.max():.1f} dBc"
