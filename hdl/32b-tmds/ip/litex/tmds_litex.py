"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

32b-tmds: «Codificador TMDS de un canal» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.tmds = m = TmdsIP(self.platform)
    self.bus.add_slave("tmds", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class TmdsIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.de = Signal(1)
        self.c = Signal(2)
        self.d = Signal(8)
        self.q = Signal(10)
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:2],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
            i_de=self.de,
            i_c=self.c,
            i_d=self.d,
            o_q=self.q,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("tmds_wb", **con)
        for f in ("ip/rtl/tmds_ip.v", "ip/rtl/tmds_wb.v", "rtl/tmds.v"):
            platform.add_source(str(AQUI.parent / f))
