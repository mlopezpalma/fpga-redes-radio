"""Banco del corrector: errores de un bit en cada posición, de dos bits al azar y mensajes buenos."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo


def sindrome(msg, largo):
    n = 112 if largo else 56
    v = msg >> (0 if largo else 56)
    return modelo.resto([(v >> (n - 1 - k)) & 1 for k in range(n)])


async def prueba(dut, casos):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val.value = 0
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    for msg, largo in casos:
        s = sindrome(msg, largo)
        dut.msg.value, dut.largo.value, dut.sindrome.value, dut.val.value = msg, largo, s, 1
        await RisingEdge(dut.clk)
        dut.val.value = 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        ref = modelo.corrige(msg, largo, s)
        got = (int(dut.msg_c.value), int(dut.ok.value), int(dut.corregido.value))
        assert int(dut.val_c.value) == 1 and got == ref, f"{msg:028X}: {got} ≠ {ref}"
        await cocotb.triggers.Timer(1, unit="ns")


BUENO = 0x8D4840D6202CC371C32CE0576098
CORTO = 0x5D4D20237A55A6 << 56


@cocotb.test()
async def un_bit(dut):
    casos = [(BUENO, 1), (CORTO, 0)]
    casos += [(BUENO ^ (1 << k), 1) for k in range(112)]
    casos += [(CORTO ^ (1 << k), 0) for k in range(56, 112)]
    await prueba(dut, casos)


def valido(rng, largo):
    """Mensaje al azar con su paridad: los datos seguidos del resto de datos·x^24 entre G(x)."""
    n = 112 if largo else 56
    d = rng.getrandbits(n - 24)
    par = modelo.resto([(d >> (n - 25 - k)) & 1 for k in range(n - 24)] + [0] * 24)
    return ((d << 24) | par) << (0 if largo else 56)


@cocotb.test()
async def aleatoria(dut):
    """Semilla 45: mensajes válidos con 0, 1 o 2 bits cambiados; con dos, el modelo dice qué hacer."""
    rng = random.Random(45)
    casos = []
    for _ in range(600):
        largo = int(rng.random() < 0.7)
        msg = valido(rng, largo)
        for _ in range(rng.choice([0, 1, 1, 2])):
            msg ^= 1 << rng.randrange(0 if largo else 56, 112)
        casos.append((msg, largo))
    await prueba(dut, casos)
    assert all(sindrome(valido(rng, 1), 1) == 0 for _ in range(20))
