"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

51a-neurona: «Neurona cuantizada de 8 bits» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.neurona = m = NeuronaIP(self.platform)
    self.bus.add_slave("neurona", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class NeuronaIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_par = stream.Endpoint([("data", 48)])
        self.source_y = stream.Endpoint([("data", 8)])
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
            i_sink_par_valid=self.sink_par.valid, o_sink_par_ready=self.sink_par.ready, i_sink_par_data=self.sink_par.data,
            i_sink_par_first=self.sink_par.first, i_sink_par_last=self.sink_par.last,
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("neurona_wb", **con)
        for f in ("ip/rtl/neurona_ip.v", "ip/rtl/neurona_wb.v", "ip/rtl/neurona_fifo.v", "rtl/neurona.v"):
            platform.add_source(str(AQUI.parent / f))
