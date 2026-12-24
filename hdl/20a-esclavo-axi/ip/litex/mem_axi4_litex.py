"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

20a-esclavo-axi: «Memoria AXI4 de 256 palabras» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.mem_axi4 = m = MemAxi4IP(self.platform)
    self.bus.add_slave("mem_axi4", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class MemAxi4IP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:8],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("mem_axi4_wb", **con)
        for f in ("ip/rtl/mem_axi4_ip.v", "ip/rtl/mem_axi4_wb.v", "ip/rtl/mem_axi4_puente.v", "rtl/axi_mem.v"):
            platform.add_source(str(AQUI.parent / f))
