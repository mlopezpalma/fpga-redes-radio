"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

55a-conv2d: «Extractor convolucional de MNIST» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.cnn = m = CnnIP(self.platform)
    self.bus.add_slave("cnn", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class CnnIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_pix = stream.Endpoint([("data", 8)])
        self.source_car = stream.Endpoint([("data", 64)])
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
            i_sink_pix_valid=self.sink_pix.valid, o_sink_pix_ready=self.sink_pix.ready, i_sink_pix_data=self.sink_pix.data,
            o_source_car_valid=self.source_car.valid, i_source_car_ready=self.source_car.ready, o_source_car_data=self.source_car.data,
            o_source_car_first=self.source_car.first, o_source_car_last=self.source_car.last,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("cnn_wb", **con)
        for f in ("ip/rtl/cnn_ip.v", "ip/rtl/cnn_wb.v", "ip/rtl/cnn_fifo.v", "../33a-sobel/rtl/ventana3x3.v", "rtl/conv3x3.v", "rtl/maxpool2.v", "rtl/cnn.v"):
            platform.add_source(str(AQUI.parent / f))
