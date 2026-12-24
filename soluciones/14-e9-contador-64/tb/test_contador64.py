"""Banco de la solución 14-e9: cada ciclo contra el modelo, y la lectura atómica
de 64 bits a través del acarreo de la mitad baja."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo


class Anfitrion:
    def __init__(self, dut):
        self.dut, self.mod, self.errores = dut, modelo.Contador(), 0
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    async def ciclo(self, adr=0, rd=0, wr=0, dato=0, rst=0):
        d = self.dut
        await FallingEdge(d.clk)
        d.rst.value, d.avs_address.value = rst, adr
        d.avs_read.value, d.avs_write.value, d.avs_writedata.value = rd, wr, dato
        await ReadOnly()
        if not rst:
            self.errores += int(d.avs_waitrequest.value) != 0
            self.errores += d.avs_readdata.value.to_unsigned() != self.mod.readdata
        self.mod.flanco(adr, rd, wr, dato, rst)
        return self.mod.readdata


async def arranca(dut):
    h = Anfitrion(dut)
    for _ in range(3):
        await h.ciclo(rst=1)
    return h


@cocotb.test()
async def atomica(dut):
    """Carga 2^32·5 − 6 y lee LO y HI mientras la mitad baja da la vuelta."""
    h = await arranca(dut)
    await h.ciclo(3, wr=1, dato=4)
    await h.ciclo(2, wr=1, dato=0xFFFF_FFFA)
    await h.ciclo(1, wr=1, dato=1)
    anterior = 0
    for k in range(12):
        lo = await h.ciclo(2, rd=1)
        await h.ciclo(0)                  # un ciclo de hueco entre las dos lecturas
        hi = await h.ciclo(3, rd=1)
        v = hi << 32 | lo
        assert v > anterior, (k, hex(v))  # nunca retrocede ni salta 2^32
        assert v - anterior < 10 or anterior == 0
        anterior = v
    assert anterior >> 32 == 5
    await h.ciclo()
    assert h.errores == 0


@cocotb.test()
async def aleatoria(dut):
    """5000 ciclos de lecturas y escrituras al azar (semilla 14)."""
    rng = random.Random(14)
    h = await arranca(dut)
    for _ in range(5000):
        adr, op = rng.randrange(4), rng.random()
        dato = rng.choice([rng.randrange(1 << 32), 0xFFFF_FFFF, 1, 3])
        if op < 0.4:
            await h.ciclo(adr, rd=1)
        elif op < 0.5:
            await h.ciclo(adr, wr=1, dato=dato)
        else:
            await h.ciclo()
    assert h.errores == 0
    await RisingEdge(dut.clk)
