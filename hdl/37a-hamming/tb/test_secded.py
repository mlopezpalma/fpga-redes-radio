"""Banco cocotb de 37a-hamming: codificador y decodificador SECDED contra modelo.py, bit a bit."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

K = 64
R = modelo.bits_paridad(K)
N = K + R + 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.cod_val.value = 0
    dut.dec_val.value = 0
    dut.dato.value = 0
    dut.recibida.value = 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, casos):
    """casos: lista de (dato, recibida) o None (ciclo sin dato). Cada caso sale LATENCIA ciclos después."""
    errores = 0
    pendientes = [None] * (modelo.LATENCIA - 1)
    for caso in casos + [None] * (modelo.LATENCIA - 1):
        if caso is not None:
            dut.dato.value, dut.recibida.value = caso
        dut.cod_val.value = dut.dec_val.value = int(caso is not None)
        pendientes.append(caso)
        await RisingEdge(dut.clk)
        await ReadOnly()
        sale = pendientes.pop(0)
        val = int(sale is not None)
        errores += int(int(dut.pal_val.value) != val) + int(int(dut.dec_val_sal.value) != val)
        if sale is not None:
            d, r = sale
            ref_d, ref_s, ref_1, ref_2 = modelo.decodifica(r, K)
            errores += int(dut.pal.value.to_unsigned() != modelo.codifica(d, K))
            errores += int(dut.corregido.value.to_unsigned() != ref_d)
            errores += int(dut.sindrome.value.to_unsigned() != ref_s)
            errores += int(int(dut.err_simple.value) != ref_1) + int(int(dut.err_doble.value) != ref_2)
        await Timer(1, unit="ns")
    assert errores == 0, f"{errores} discrepancias con el modelo"


@cocotb.test()
async def sin_errores(dut):
    """Datos notables y al azar: la palabra recibida intacta devuelve el dato sin avisos."""
    await arranca(dut)
    rng = random.Random(1)
    datos = [0, (1 << K) - 1, 0x0123456789ABCDEF] + [rng.getrandbits(K) for _ in range(50)]
    await flujo(dut, [(d, modelo.codifica(d, K)) for d in datos])
    for d in datos:
        assert modelo.decodifica(modelo.codifica(d, K), K) == (d, 0, 0, 0)


@cocotb.test()
async def un_error(dut):
    """Cada una de las N posiciones cambiada: el dato sale corregido y err_simple a 1."""
    await arranca(dut)
    d = 0xDEADBEEF01234567
    c = modelo.codifica(d, K)
    casos = [(d, c ^ (1 << p)) for p in range(N)]
    for _, r in casos:
        assert modelo.decodifica(r, K)[0] == d and modelo.decodifica(r, K)[2] == 1
    await flujo(dut, casos)


@cocotb.test()
async def dos_errores(dut):
    """300 parejas de posiciones al azar: siempre err_doble y nunca una corrección falsa."""
    await arranca(dut)
    rng = random.Random(2)
    casos = []
    for _ in range(300):
        d = rng.getrandbits(K)
        p, q = rng.sample(range(N), 2)
        casos.append((d, modelo.codifica(d, K) ^ (1 << p) ^ (1 << q)))
        assert modelo.decodifica(casos[-1][1], K)[2:] == (0, 1)
    await flujo(dut, casos)


@cocotb.test()
async def aleatoria(dut):
    """2000 palabras con 0 a 3 errores al azar (semilla 32), con huecos sin dato."""
    await arranca(dut)
    rng = random.Random(32)
    casos = []
    for _ in range(2000):
        d = rng.getrandbits(K)
        r = modelo.codifica(d, K)
        for p in rng.sample(range(N), rng.choice([0, 0, 1, 1, 2, 3])):
            r ^= 1 << p
        casos.append((d, r))
        if rng.random() < 0.2:
            casos.append(None)
    await flujo(dut, casos)
