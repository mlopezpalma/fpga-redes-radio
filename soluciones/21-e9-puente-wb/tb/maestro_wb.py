"""Maestro Wishbone B4 clásico (copia del de 19a): sube CYC y STB, espera ACK o ERR."""
import random

from cocotb.triggers import ReadOnly, RisingEdge, Timer


class MaestroWb:
    def __init__(self, dut, hueco=0.0, semilla=19):
        self.dut, self.hueco, self.rng = dut, hueco, random.Random(semilla)
        self.reposo()

    def reposo(self):
        d = self.dut
        for s in ("wb_cyc_i", "wb_stb_i", "wb_we_i", "wb_adr_i", "wb_sel_i", "wb_dat_i"):
            getattr(d, s).value = 0

    async def acceso(self, adr, we, dato=0, sel=0xF):
        """Un ciclo de bus; devuelve (dato leído o None, ciclos hasta el ack)."""
        d = self.dut
        while self.rng.random() < self.hueco:      # ciclos sin petición entre accesos
            await RisingEdge(d.clk)
        d.wb_cyc_i.value = 1
        d.wb_stb_i.value = 1
        d.wb_we_i.value = we
        d.wb_adr_i.value = adr
        d.wb_sel_i.value = sel
        d.wb_dat_i.value = dato
        ciclos = 0
        while True:
            await RisingEdge(d.clk)
            ciclos += 1
            await ReadOnly()
            if int(d.wb_ack_o.value) or int(d.wb_err_o.value):
                self.err = int(d.wb_err_o.value)
                leido = None if we else d.wb_dat_o.value.to_unsigned()
                break
            assert ciclos < 16, "el esclavo no responde"
        await Timer(1, unit="ns")                  # sale de la fase de solo lectura
        self.reposo()                              # baja STB y CYC tras el ack
        return leido, ciclos

    async def escribe(self, adr, dato, sel=0xF):
        return (await self.acceso(adr, 1, dato, sel))[1]

    async def lee(self, adr):
        return (await self.acceso(adr, 0))[0]
