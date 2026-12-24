"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

04a-coma-fija: «Ganancia en coma fija Q1.15» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.ganancia_q = m = GananciaQIP(self.platform)
    self.bus.add_slave("ganancia_q", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class GananciaQIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_a = stream.Endpoint([("data", 16)])
        self.source_y = stream.Endpoint([("data", 16)])
        self.irq = Signal()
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
            i_sink_a_valid=self.sink_a.valid, o_sink_a_ready=self.sink_a.ready, i_sink_a_data=self.sink_a.data,
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("ganancia_q_wb", **con)
        for f in ("ip/rtl/ganancia_q_ip.v", "ip/rtl/ganancia_q_wb.v", "ip/rtl/ganancia_q_fifo.v", "rtl/coma_fija.v"):
            platform.add_source(str(AQUI.parent / f))
