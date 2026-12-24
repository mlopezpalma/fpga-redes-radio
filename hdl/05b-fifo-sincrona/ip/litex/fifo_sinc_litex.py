"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

05b-fifo-sincrona: «FIFO síncrona de 512 palabras» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.fifo_sinc = m = FifoSincIP(self.platform)
    self.bus.add_slave("fifo_sinc", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class FifoSincIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_x = stream.Endpoint([("data", 16)])
        self.source_y = stream.Endpoint([("data", 16)])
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
            i_sink_x_valid=self.sink_x.valid, o_sink_x_ready=self.sink_x.ready, i_sink_x_data=self.sink_x.data,
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("fifo_sinc_wb", **con)
        for f in ("ip/rtl/fifo_sinc_ip.v", "ip/rtl/fifo_sinc_wb.v", "ip/rtl/fifo_sinc_fifo.v", "rtl/fifo_sincrona.v"):
            platform.add_source(str(AQUI.parent / f))
