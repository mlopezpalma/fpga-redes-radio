"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

47a-costas: «Lazo de Costas BPSK y QPSK» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.costas = m = CostasIP(self.platform)
    self.bus.add_slave("costas", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class CostasIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.ent_i = Signal(12)
        self.ent_q = Signal(12)
        self.sal_i = Signal(13)
        self.sal_q = Signal(13)
        self.err = Signal(14)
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
            i_ent_i=self.ent_i,
            i_ent_q=self.ent_q,
            o_sal_i=self.sal_i,
            o_sal_q=self.sal_q,
            o_err=self.err,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("costas_wb", **con)
        for f in ("ip/rtl/costas_ip.v", "ip/rtl/costas_wb.v", "../43a-nco/rtl/nco.v", "rtl/costas.v"):
            platform.add_source(str(AQUI.parent / f))
