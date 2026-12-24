"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

20b-conmutador-axis: «Conmutador AXI4-Stream de 4 a 2» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.conmutador = m = ConmutadorIP(self.platform)
    self.bus.add_slave("conmutador", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class ConmutadorIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_x0 = stream.Endpoint([("data", 16)])
        self.sink_x1 = stream.Endpoint([("data", 16)])
        self.sink_x2 = stream.Endpoint([("data", 16)])
        self.sink_x3 = stream.Endpoint([("data", 16)])
        self.source_y0 = stream.Endpoint([("data", 16)])
        self.source_y1 = stream.Endpoint([("data", 16)])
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
            i_sink_x0_valid=self.sink_x0.valid, o_sink_x0_ready=self.sink_x0.ready, i_sink_x0_data=self.sink_x0.data,
            i_sink_x0_first=self.sink_x0.first, i_sink_x0_last=self.sink_x0.last,
            i_sink_x1_valid=self.sink_x1.valid, o_sink_x1_ready=self.sink_x1.ready, i_sink_x1_data=self.sink_x1.data,
            i_sink_x1_first=self.sink_x1.first, i_sink_x1_last=self.sink_x1.last,
            i_sink_x2_valid=self.sink_x2.valid, o_sink_x2_ready=self.sink_x2.ready, i_sink_x2_data=self.sink_x2.data,
            i_sink_x2_first=self.sink_x2.first, i_sink_x2_last=self.sink_x2.last,
            i_sink_x3_valid=self.sink_x3.valid, o_sink_x3_ready=self.sink_x3.ready, i_sink_x3_data=self.sink_x3.data,
            i_sink_x3_first=self.sink_x3.first, i_sink_x3_last=self.sink_x3.last,
            o_source_y0_valid=self.source_y0.valid, i_source_y0_ready=self.source_y0.ready, o_source_y0_data=self.source_y0.data,
            o_source_y0_first=self.source_y0.first, o_source_y0_last=self.source_y0.last,
            o_source_y1_valid=self.source_y1.valid, i_source_y1_ready=self.source_y1.ready, o_source_y1_data=self.source_y1.data,
            o_source_y1_first=self.source_y1.first, o_source_y1_last=self.source_y1.last,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("conmutador_wb", **con)
        for f in ("ip/rtl/conmutador_ip.v", "ip/rtl/conmutador_wb.v", "rtl/conmutador.v"):
            platform.add_source(str(AQUI.parent / f))
