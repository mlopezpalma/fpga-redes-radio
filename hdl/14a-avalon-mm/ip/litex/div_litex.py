"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

14a-avalon-mm: «Divisor entero de 32 bits» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.div = m = DivIP(self.platform)
    self.bus.add_slave("div", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class DivIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:3],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("div_wb", **con)
        for f in ("ip/rtl/div_ip.v", "ip/rtl/div_wb.v", "ip/rtl/div_puente.v", "rtl/divisor_avalon.v"):
            platform.add_source(str(AQUI.parent / f))
