"""Banco cocotb del CRC paralelo: cada palabra contra modelo.py, y el CRC-32 contra zlib."""
import random
import sys
import zlib
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

P = modelo.CRC32


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.inicio.value = 0
    dut.dato_val.value = 0
    dut.dato.value = 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def mensaje(dut, datos, huecos=0.0, rng=None):
    """Envía un mensaje (inicio con la primera palabra) y compara el CRC tras cada palabra."""
    s = P["INIT"]
    k, errores = 0, 0
    while k < len(datos):
        val = not (rng and rng.random() < huecos)
        dut.dato_val.value = int(val)
        dut.inicio.value = int(k == 0 and val)
        dut.dato.value = datos[k] if val else rng.randrange(256)
        await RisingEdge(dut.clk)
        if val:
            s = modelo.paso(s, datos[k], 8, **P)
            k += 1
        await ReadOnly()
        if k > 0:   # antes de la primera palabra el diseño aún guarda el mensaje anterior
            errores += int(dut.crc.value) != s ^ P["XOROUT"]
        await cocotb.triggers.Timer(1, unit="ns")
    dut.dato_val.value = 0
    dut.inicio.value = 0
    assert errores == 0, f"{errores} palabras con un CRC distinto del modelo"
    return int(dut.crc.value), int(dut.residuo_ok.value)


@cocotb.test()
async def valor_de_control(dut):
    """«123456789» da 0xCBF43926 (el valor de control del CRC-32), y el residuo es el del modelo."""
    await arranca(dut)
    c, _ = await mensaje(dut, list(b"123456789"))
    assert c == 0xCBF43926 == zlib.crc32(b"123456789"), hex(c)
    _, ok = await mensaje(dut, modelo.con_crc(list(b"123456789"), **P))
    assert ok == 1 and modelo.residuo(**P) == 0xDEBB20E3


@cocotb.test()
async def matriz(dut):
    """La matriz de la teoría (A^8, B_8) da los mismos estados que el LFSR bit a bit."""
    a, b = modelo.matrices(8, **P)
    rng = random.Random(29)
    for _ in range(2000):
        s, d = rng.getrandbits(32), rng.getrandbits(8)
        assert modelo.paso_matriz(s, d, a, b) == modelo.paso(s, d, 8, **P)
    bits = modelo.bits_de(list(b"FPGA"), 8, **P)
    assert modelo.crc_serie(bits, **P) == zlib.crc32(b"FPGA")
    await arranca(dut)
    c, _ = await mensaje(dut, list(b"FPGA"))
    assert c == zlib.crc32(b"FPGA")


@cocotb.test()
async def aleatoria(dut):
    """60 mensajes de 1 a 300 bytes al azar (semilla 29), con un 25 % de ciclos sin dato;
    con su CRC detrás, residuo_ok debe subir; con un bit cambiado, no."""
    await arranca(dut)
    rng = random.Random(29)
    for k in range(60):
        datos = [rng.randrange(256) for _ in range(rng.randint(1, 300))]
        c, _ = await mensaje(dut, datos, huecos=0.25, rng=rng)
        assert c == zlib.crc32(bytes(datos))
        trama = modelo.con_crc(datos, **P)
        if k % 2:
            i = rng.randrange(len(trama))
            trama[i] ^= 1 << rng.randrange(8)
        _, ok = await mensaje(dut, trama, huecos=0.25, rng=rng)
        assert ok == (k % 2 == 0)


@cocotb.test()
async def tramas_seguidas(dut):
    """Traza: dos mensajes seguidos sin hueco; inicio en la primera palabra de cada uno."""
    t = Traza(dut, ["inicio", "dato_val", "dato", "crc", "residuo_ok"], "34c-crc-tramas")
    await arranca(dut)
    captura = cocotb.start_soon(t.captura(16))
    await mensaje(dut, modelo.con_crc(list(b"FPGA"), **P))
    await mensaje(dut, list(b"UART"))
    for _ in range(4):
        await RisingEdge(dut.clk)
    await captura
    t.guarda()
