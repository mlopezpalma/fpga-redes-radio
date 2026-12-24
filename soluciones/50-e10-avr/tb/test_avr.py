"""Banco del formateador: los bytes, uno a uno, iguales al texto del modelo, con dato_listo al azar."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo


async def prueba(dut, mensajes, rng):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val.value = 0
    dut.dato_listo.value = 0
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    esperado = [b for m, lg in mensajes for b in modelo.texto(m, lg)]
    recibido, pend = [], list(mensajes)
    for _ in range(40 * len(mensajes) * 4):
        listo = int(rng.random() < 0.6)
        dut.dato_listo.value = listo
        if pend:
            dut.msg.value, dut.largo.value = pend[0]
        dut.val.value = int(bool(pend))
        await ReadOnly()
        acepta = bool(pend) and int(dut.listo.value)
        if int(dut.dato_val.value) and listo:
            recibido.append(int(dut.dato.value))
        await RisingEdge(dut.clk)
        if acepta:
            pend.pop(0)
        await Timer(1, unit="ns")
        if not pend and len(recibido) == len(esperado):
            break
    assert bytes(recibido) == bytes(esperado), f"{bytes(recibido)[:60]} ≠ {bytes(esperado)[:60]}"


@cocotb.test()
async def conocidos(dut):
    msgs = [(0x8D4840D6202CC371C32CE0576098, 1), (0x5D4D20237A55A6 << 56, 0)]
    await prueba(dut, msgs, random.Random(1))


@cocotb.test()
async def aleatoria(dut):
    """Semilla 45: 60 mensajes largos y cortos al azar."""
    rng = random.Random(45)
    msgs = []
    for _ in range(60):
        lg = int(rng.random() < 0.7)
        msgs.append((rng.getrandbits(112) if lg else rng.getrandbits(56) << 56, lg))
    await prueba(dut, msgs, rng)
