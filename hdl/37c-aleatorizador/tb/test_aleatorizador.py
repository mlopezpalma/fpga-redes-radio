"""Banco cocotb de 37c-aleatorizador: contra modelo.py bit a bit y contra la norma IEEE 802.11."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

# IEEE 802.11-2020, 17.3.5.5: los 127 bits que da el aleatorizador con el estado a unos
NORMA = ("00001110 11110010 11001001 00000010 00100110 00101110 10110110 00001100 "
         "11010100 11100111 10110100 00101010 11111010 01010001 10111000 1111111")


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("carga", "semilla", "autosinc", "deshacer", "x_val", "x"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def pasa(dut, bits, semilla=0x7F, autosinc=0, deshacer=0, huecos=0.0, rng=None):
    """Carga la semilla, pasa los bits (con ciclos sin dato) y devuelve la salida."""
    dut.autosinc.value, dut.deshacer.value = autosinc, deshacer
    dut.semilla.value, dut.carga.value = semilla, 1
    await RisingEdge(dut.clk)
    dut.carga.value = 0
    sal = []
    for b in bits:
        while rng is not None and rng.random() < huecos:
            dut.x_val.value = 0
            await RisingEdge(dut.clk)
            await ReadOnly()
            assert int(dut.y_val.value) == 0
            await Timer(1, unit="ns")
        dut.x_val.value, dut.x.value = 1, b
        await RisingEdge(dut.clk)
        await ReadOnly()
        assert int(dut.y_val.value) == 1
        sal.append(int(dut.y.value))
        await Timer(1, unit="ns")
    dut.x_val.value = 0
    return sal


@cocotb.test()
async def norma_80211(dut):
    """Con mensaje de ceros y semilla a unos sale la secuencia de la norma, de periodo 127."""
    await arranca(dut)
    norma = [int(c) for c in NORMA if c in "01"]
    assert modelo.secuencia_80211() == norma
    sal = await pasa(dut, [0] * 254)
    assert sal == norma + norma


@cocotb.test()
async def ida_y_vuelta(dut):
    """Aditivo y autosincronizado: deshacer lo aleatorizado devuelve el mensaje."""
    await arranca(dut)
    rng = random.Random(7)
    msg = [rng.getrandbits(1) for _ in range(300)]
    for auto in (0, 1):
        a = await pasa(dut, msg, 0x5D, auto, 0)
        assert a == modelo.procesa(msg, 0x5D, auto, 0)
        b = await pasa(dut, a, 0x5D if not auto else 0x00, auto, 1 if auto else 0)
        assert b == msg if not auto else b[7:] == msg[7:]


@cocotb.test()
async def multiplica_errores(dut):
    """Autosincronizado: un bit erróneo en el canal da tres errores al deshacer (peso del polinomio)."""
    await arranca(dut)
    rng = random.Random(3)
    msg = [rng.getrandbits(1) for _ in range(100)]
    a = modelo.procesa(msg, 0x11, 1, 0)
    a[40] ^= 1
    b = await pasa(dut, a, 0x11, 1, 1)
    errores = [k for k in range(100) if b[k] != msg[k]]
    assert errores == [40, 44, 47], errores


@cocotb.test()
async def aleatoria(dut):
    """Diez tramas al azar (semilla 32) en los tres modos, con un 20 % de ciclos sin dato."""
    await arranca(dut)
    rng = random.Random(32)
    for _ in range(10):
        msg = [rng.getrandbits(1) for _ in range(rng.randrange(1, 200))]
        sem, auto, desh = rng.randrange(1, 128), rng.getrandbits(1), rng.getrandbits(1)
        sal = await pasa(dut, msg, sem, auto, desh, 0.2, rng)
        assert sal == modelo.procesa(msg, sem, auto, desh)
