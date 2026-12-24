"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

39a-clarke-park: «Transformadas de Clarke y Park con CORDIC» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.clarke_park = m = ClarkeParkIP(self.platform)
    self.bus.add_slave("clarke_park", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class ClarkeParkIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_iab = stream.Endpoint([("data", 48)])
        self.source_idq = stream.Endpoint([("data", 40)])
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
            i_sink_iab_valid=self.sink_iab.valid, o_sink_iab_ready=self.sink_iab.ready, i_sink_iab_data=self.sink_iab.data,
            o_source_idq_valid=self.source_idq.valid, i_source_idq_ready=self.source_idq.ready, o_source_idq_data=self.source_idq.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("clarke_park_wb", **con)
        for f in ("ip/rtl/clarke_park_ip.v", "ip/rtl/clarke_park_wb.v", "ip/rtl/clarke_park_fifo.v", "../43b-cordic/rtl/cordic.v", "rtl/clarke_park.v"):
            platform.add_source(str(AQUI.parent / f))
