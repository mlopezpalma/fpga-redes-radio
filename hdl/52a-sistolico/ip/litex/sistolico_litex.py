"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

52a-sistolico: «Array sistólico 4 × 4 de enteros de 8 bits» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.sistolico = m = SistolicoIP(self.platform)
    self.bus.add_slave("sistolico", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class SistolicoIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_ab = stream.Endpoint([("data", 64)])
        self.source_c = stream.Endpoint([("data", 384)])
        self.irq = Signal()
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
            i_sink_ab_valid=self.sink_ab.valid, o_sink_ab_ready=self.sink_ab.ready, i_sink_ab_data=self.sink_ab.data,
            i_sink_ab_first=self.sink_ab.first, i_sink_ab_last=self.sink_ab.last,
            o_source_c_valid=self.source_c.valid, i_source_c_ready=self.source_c.ready, o_source_c_data=self.source_c.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("sistolico_wb", **con)
        for f in ("ip/rtl/sistolico_ip.v", "ip/rtl/sistolico_wb.v", "ip/rtl/sistolico_fifo.v", "rtl/sistolico.v"):
            platform.add_source(str(AQUI.parent / f))
