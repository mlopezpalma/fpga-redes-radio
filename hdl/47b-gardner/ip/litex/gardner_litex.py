"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

47b-gardner: «Recuperación de reloj de Gardner» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.gardner = m = GardnerIP(self.platform)
    self.bus.add_slave("gardner", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class GardnerIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_s = stream.Endpoint([("data", 16)])
        self.ent = Signal(12)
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
            o_source_s_valid=self.source_s.valid, i_source_s_ready=self.source_s.ready, o_source_s_data=self.source_s.data,
            i_ent=self.ent,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("gardner_wb", **con)
        for f in ("ip/rtl/gardner_ip.v", "ip/rtl/gardner_wb.v", "ip/rtl/gardner_fifo.v", "rtl/gardner.v"):
            platform.add_source(str(AQUI.parent / f))
