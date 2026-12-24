"""Banco del ejercicio 9: CRC-32 con 32 bits por ciclo, contra modelo.py y contra zlib."""
import random
import zlib

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge, Timer
import modelo


async def mensaje(dut, datos):
    s, errores = modelo.P["INIT"], 0
    for k, w in enumerate(modelo.palabras(datos)):
        dut.dato.value, dut.dato_val.value, dut.inicio.value = w, 1, int(k == 0)
        await RisingEdge(dut.clk)
        s = modelo.paso(s, w)
        await ReadOnly()
        errores += int(dut.crc.value) != s ^ modelo.P["XOROUT"]
        await Timer(1, unit="ns")
    dut.dato_val.value, dut.inicio.value = 0, 0
    assert errores == 0
    return int(dut.crc.value), int(dut.residuo_ok.value)


@cocotb.test()
async def aleatoria(dut):
    """50 mensajes de 4 a 400 bytes (múltiplos de 4, semilla 2909); con su CRC, residuo_ok."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.dato_val.value, dut.inicio.value, dut.dato.value = 1, 0, 0, 0
    await ClockCycles(dut.clk, 2)
    dut.rst.value = 0
    rng = random.Random(2909)
    c, _ = await mensaje(dut, list(b"12345678"))
    assert c == zlib.crc32(b"12345678")
    for _ in range(50):
        datos = [rng.randrange(256) for _ in range(4 * rng.randint(1, 100))]
        c, _ = await mensaje(dut, datos)
        assert c == zlib.crc32(bytes(datos))
        _, ok = await mensaje(dut, modelo.base.con_crc(datos, **modelo.P))
        assert ok == 1
