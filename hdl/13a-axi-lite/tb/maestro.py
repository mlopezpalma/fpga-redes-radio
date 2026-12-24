"""Maestro AXI4-Lite para cocotb, escrito a mano para que se vea el protocolo.

Cada canal es un apretón de manos (VALID y READY): el dato pasa en el
flanco en que los dos valen 1. El maestro retrasa sus VALID (probabilidad p
de ponerlo en cada ciclo) y baja al azar los READY de B y R (probabilidad q
de tenerlo a 1). Puesto VALID, no baja hasta el apretón, como exige la
norma; READY puede subir y bajar cuando quiera.
"""
import random

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge
from cocotb.utils import get_sim_time


class MaestroAxiLite:
    def __init__(self, dut, p=1.0, q=1.0, semilla=13):
        self.dut, self.p, self.q = dut, p, q
        self.rng = random.Random(semilla)
        for s in ("awvalid", "wvalid", "bready", "arvalid", "rready",
                  "awaddr", "araddr", "wdata", "wstrb"):
            getattr(dut, "s_axi_" + s).value = 0

    @property
    def ciclo(self):
        """Ciclos de reloj (10 ns) desde el comienzo de la simulación."""
        return round(get_sim_time("ns") / 10)

    async def _espera_azar(self, extra=0):
        for _ in range(extra):
            await RisingEdge(self.dut.clk)
        while self.rng.random() >= self.p:
            await RisingEdge(self.dut.clk)

    async def _envia(self, campos, valid, ready, extra=0):
        """Pone los campos y VALID, y espera al flanco del apretón."""
        await self._espera_azar(extra)
        for nombre, v in campos.items():
            getattr(self.dut, nombre).value = v
        valid.value = 1
        while True:
            await ReadOnly()
            ok = int(ready.value) == 1
            await RisingEdge(self.dut.clk)
            if ok:
                break
        valid.value = 0

    async def _recibe(self, valid, ready, campos):
        """READY al azar en cada ciclo; da los campos del ciclo del apretón."""
        while True:
            r = 1 if self.rng.random() < self.q else 0
            ready.value = r
            await ReadOnly()
            if r and int(valid.value) == 1:
                datos = {c: int(getattr(self.dut, c).value) for c in campos}
                await RisingEdge(self.dut.clk)
                ready.value = 0
                return datos
            await RisingEdge(self.dut.clk)

    async def escribe(self, direccion, dato, strb=0xF, retraso_aw=0, retraso_w=0):
        """Devuelve (BRESP, ciclos desde el primer VALID hasta el apretón de B)."""
        d = self.dut
        t0 = self.ciclo
        aw = cocotb.start_soon(self._envia(
            {"s_axi_awaddr": direccion}, d.s_axi_awvalid, d.s_axi_awready,
            retraso_aw))
        w = cocotb.start_soon(self._envia(
            {"s_axi_wdata": dato, "s_axi_wstrb": strb}, d.s_axi_wvalid,
            d.s_axi_wready, retraso_w))
        b = await self._recibe(d.s_axi_bvalid, d.s_axi_bready, ["s_axi_bresp"])
        await aw
        await w
        return b["s_axi_bresp"], self.ciclo - t0

    async def lee(self, direccion):
        """Devuelve (RDATA, RRESP, ciclos desde ARVALID hasta el apretón de R)."""
        d = self.dut
        t0 = self.ciclo
        ar = cocotb.start_soon(self._envia(
            {"s_axi_araddr": direccion}, d.s_axi_arvalid, d.s_axi_arready))
        r = await self._recibe(d.s_axi_rvalid, d.s_axi_rready,
                               ["s_axi_rdata", "s_axi_rresp"])
        await ar
        return r["s_axi_rdata"], r["s_axi_rresp"], self.ciclo - t0
