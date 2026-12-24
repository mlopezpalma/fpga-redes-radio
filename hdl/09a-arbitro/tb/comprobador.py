"""Comprobador del árbitro: conduce, compara con el modelo y vigila el protocolo."""
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


class Comprobador:
    def __init__(self, dut, N=4):
        self.dut, self.N = dut, N
        self.ref = modelo.Arbitro(N)             # la especificación
        self.cob = modelo.Cobertura(N)           # qué casos se han visto
        self.espera = [0] * N
        self.ciclos = 0

    async def flanco(self, req, rst=0):
        await FallingEdge(self.dut.clk)          # conduce lejos del flanco activo
        self.dut.req.value, self.dut.rst.value = req, rst
        await RisingEdge(self.dut.clk)
        await ReadOnly()
        gnt = int(self.dut.gnt.value)
        esperado = self.ref.paso(req, rst)
        self.ciclos += 1
        c = f"ciclo {self.ciclos}, req={req:04b}"
        assert gnt == esperado, f"{c}: gnt={gnt:04b}, modelo {esperado:04b}"
        if rst:
            self.espera = [0] * self.N
            return gnt
        # aserciones del protocolo: valen para cualquier árbitro, no solo para este
        assert gnt & (gnt - 1) == 0, f"{c}: dos concesiones {gnt:04b}"
        assert gnt & ~req == 0, f"{c}: concede sin petición"
        assert (gnt != 0) == (req != 0), f"{c}: ciclo perdido"
        for i in range(self.N):
            servido, pide = (gnt >> i) & 1, (req >> i) & 1
            self.espera[i] = 0 if servido or not pide else self.espera[i] + 1
            assert self.espera[i] <= modelo.espera_maxima(self.N), \
                f"{c}: inanición de {i}"
        self.cob.muestra(req, gnt)
        return gnt
