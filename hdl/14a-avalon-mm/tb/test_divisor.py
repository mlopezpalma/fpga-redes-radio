"""Banco cocotb de 14a-avalon-mm: un anfitrión Avalon-MM que compara cada ciclo
con el modelo.

En cada ciclo el banco pone las entradas en el flanco de bajada, lee waitrequest
(combinacional) y readdata (registro) antes del flanco de subida, los compara con
modelo.Divisor y aplica el flanco al modelo.
"""
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"


class Anfitrion:
    def __init__(self, dut, traza=None):
        self.dut, self.mod, self.traza = dut, modelo.Divisor(), traza
        self.errores = 0
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    async def ciclo(self, adr=0, rd=0, wr=0, dato=0, be=0xF, rst=0):
        d = self.dut
        await FallingEdge(d.clk)
        d.rst.value, d.avs_address.value, d.avs_read.value = rst, adr, rd
        d.avs_write.value, d.avs_writedata.value = wr, dato
        d.avs_byteenable.value = be
        await ReadOnly()
        esp = int(d.avs_waitrequest.value)
        if not rst:
            self.errores += esp != self.mod.espera(adr, rd, wr)
            self.errores += d.avs_readdata.value.to_unsigned() != self.mod.readdata
        if self.traza:
            self.traza.muestra()
        self.mod.flanco(adr, rd, wr, dato, be, rst)
        return esp

    async def reset(self):
        for _ in range(3):
            await self.ciclo(rst=1)

    async def escribe(self, adr, dato, be=0xF):
        """Mantiene la orden mientras waitrequest = 1; da los ciclos de espera."""
        n = 0
        while await self.ciclo(adr, 0, 1, dato, be):
            n += 1
        return n

    async def lee(self, adr):
        """Latencia fija de 1: el dato es el del modelo tras el flanco que acepta."""
        n = 0
        while await self.ciclo(adr, 1):
            n += 1
        return self.mod.readdata, n

    async def libre(self, n=1):
        for _ in range(n):
            await self.ciclo()

    def comprueba(self):
        assert self.errores == 0, f"{self.errores} ciclos distintos del modelo"


async def divide(h, a, d):
    await h.escribe(2, a)
    await h.escribe(3, d)
    q, _ = await h.lee(4)
    r, _ = await h.lee(5)
    await h.libre()                   # aquí se compara el dato de la última lectura
    return q, r


@cocotb.test()
async def identificacion(dut):
    h = Anfitrion(dut)
    await h.reset()
    v, _ = await h.lee(0)
    e, _ = await h.lee(1)
    await h.libre()
    assert v == modelo.ID and e == 0
    h.comprueba()


@cocotb.test()
async def dirigidas(dut):
    """Casos límite contra el modelo y contra la aritmética de Python."""
    h = Anfitrion(dut)
    await h.reset()
    m = modelo.MASCARA
    for a, d in [(100, 7), (m, 1), (m, m), (0, 5), (5, 9), (m, 0x10000),
                 (0x8000_0000, 3), (123_456_789, 0), (1, 1)]:
        q, r = await divide(h, a, d)
        assert (q, r) == ((a // d, a % d) if d else (m, a)), (a, d, q, r)
        e, _ = await h.lee(1)
        await h.libre()
        assert e == (2 if d == 0 else 0)
    # byteenable: solo el byte 1 del dividendo y los bytes 0 y 2 del divisor
    await h.escribe(2, 0x1111_1111)
    await h.escribe(2, 0xAABB_CCDD, be=0b0010)
    await h.escribe(3, 0x0000_0001)
    await h.escribe(3, 0x0102_0304, be=0b0101)
    v, _ = await h.lee(2)
    w, _ = await h.lee(3)
    q, _ = await h.lee(4)
    await h.libre()
    assert v == 0x1111_CC11 and w == 0x0002_0004 and q == 0x1111_CC11 // 0x0002_0004
    h.comprueba()


@cocotb.test()
async def espera_medida(dut):
    """Ciclos de waitrequest al leer el cociente k ciclos después de lanzar."""
    h = Anfitrion(dut)
    await h.reset()
    medidas = []
    for k in range(1, 37):
        await h.escribe(2, 1_000_000 + k)
        await h.escribe(3, 7)
        await h.libre(k - 1)
        q, n = await h.lee(4)
        await h.libre(2)
        medidas.append((k, n))
        assert n == modelo.ciclos_espera(k) and q == (1_000_000 + k) // 7, (k, n, q)
    dut._log.info("espera(k): %s", medidas)
    h.comprueba()


@cocotb.test()
async def aleatoria(dut):
    """6000 ciclos de tráfico al azar (semilla 14): órdenes, huecos y byteenable."""
    rng = random.Random(14)
    h = Anfitrion(dut)
    await h.reset()
    orden = None
    for _ in range(6000):
        if orden is None and rng.random() < 0.7:
            adr = rng.choice([0, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 7])
            wr = rng.random() < 0.45
            dato = rng.choice([rng.randrange(1 << 32), rng.randrange(1, 1000), 0])
            orden = (adr, int(not wr), int(wr), dato, rng.randrange(16) or 0xF)
        if orden is None:
            await h.ciclo()
        elif not await h.ciclo(*orden):
            orden = None
    h.comprueba()


@cocotb.test()
async def traza(dut):
    """Traza: dos escrituras, una lectura que espera y lecturas seguidas."""
    senales = ["avs_address", "avs_write", "avs_read", "avs_writedata",
               "avs_waitrequest", "avs_readdata", "ocupado"]
    t = Traza(dut, senales, "14a-avalon-division") if ICARUS else None
    h = Anfitrion(dut, t)
    await h.reset()
    await h.escribe(2, 100)
    await h.escribe(3, 7)
    await h.lee(4)                        # espera W ciclos
    await h.libre(2)
    await h.lee(5)
    await h.libre(2)
    await h.lee(1)                        # dos lecturas seguidas: una por ciclo
    await h.lee(3)
    await h.libre(3)
    if t:
        t.guarda()
    h.comprueba()
    await RisingEdge(dut.clk)
