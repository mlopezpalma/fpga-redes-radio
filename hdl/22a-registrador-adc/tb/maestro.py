"""Maestro AXI4-Lite para cocotb: el de 13a-axi-lite con el prefijo de los puertos como parámetro.

Cada canal es un apretón de manos (VALID y READY). El maestro retrasa sus VALID (probabilidad p de ponerlo en
cada ciclo) y baja al azar los READY de B y R (probabilidad q de tenerlo a 1); puesto VALID, no baja hasta el
apretón, como exige la norma.
"""
import random

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge


class MaestroAxiLite:
    def __init__(self, dut, pre="s_axi_lite_", p=1.0, q=1.0, semilla=22):
        self.dut, self.pre, self.p, self.q = dut, pre, p, q
        self.rng = random.Random(semilla)
        for s in ("awvalid", "wvalid", "bready", "arvalid", "rready", "awaddr", "araddr", "wdata", "wstrb"):
            self.s(s).value = 0

    def s(self, nombre):
        return getattr(self.dut, self.pre + nombre)

    async def _espera_azar(self):
        while self.rng.random() >= self.p:
            await RisingEdge(self.dut.clk)

    async def _envia(self, campos, valid, ready):
        await self._espera_azar()
        for nombre, v in campos.items():
            self.s(nombre).value = v
        valid.value = 1
        while True:
            await ReadOnly()
            ok = int(ready.value) == 1
            await RisingEdge(self.dut.clk)
            if ok:
                break
        valid.value = 0

    async def _recibe(self, valid, ready, campos):
        while True:
            r = 1 if self.rng.random() < self.q else 0
            ready.value = r
            await ReadOnly()
            if r and int(valid.value) == 1:
                datos = {c: int(self.s(c).value) for c in campos}
                await RisingEdge(self.dut.clk)
                ready.value = 0
                return datos
            await RisingEdge(self.dut.clk)

    async def escribe(self, direccion, dato, strb=0xF):
        aw = cocotb.start_soon(self._envia({"awaddr": direccion}, self.s("awvalid"), self.s("awready")))
        w = cocotb.start_soon(self._envia({"wdata": dato, "wstrb": strb}, self.s("wvalid"), self.s("wready")))
        b = await self._recibe(self.s("bvalid"), self.s("bready"), ["bresp"])
        await aw
        await w
        return b["bresp"]

    async def lee(self, direccion):
        ar = cocotb.start_soon(self._envia({"araddr": direccion}, self.s("arvalid"), self.s("arready")))
        r = await self._recibe(self.s("rvalid"), self.s("rready"), ["rdata", "rresp"])
        await ar
        return r["rdata"], r["rresp"]
