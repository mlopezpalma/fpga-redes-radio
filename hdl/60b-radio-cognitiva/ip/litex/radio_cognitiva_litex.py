"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

60b-radio-cognitiva: «Radio cognitiva» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.radio_cognitiva = m = RadioCognitivaIP(self.platform)
    self.bus.add_slave("radio_cognitiva", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class RadioCognitivaIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_ocu = stream.Endpoint([("data", 16)])
        self.source_cls = stream.Endpoint([("data", 128)])
        self.irq = Signal()
        self.x = Signal(12)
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
            o_source_ocu_valid=self.source_ocu.valid, i_source_ocu_ready=self.source_ocu.ready, o_source_ocu_data=self.source_ocu.data,
            o_source_cls_valid=self.source_cls.valid, i_source_cls_ready=self.source_cls.ready, o_source_cls_data=self.source_cls.data,
            o_irq=self.irq,
            i_x=self.x,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("radio_cognitiva_wb", **con)
        for f in ("ip/rtl/radio_cognitiva_ip.v", "ip/rtl/radio_cognitiva_wb.v", "ip/rtl/radio_cognitiva_fifo.v", "rtl/radio_cognitiva.v", "rtl/rasgos.v", "../../soluciones/28-e10-espectrometro/rtl/espectrometro.v", "../28a-fft/rtl/fft.v", "../60a-cfar/rtl/cfar.v", "../44a-ddc/rtl/ddc.v", "../43a-nco/rtl/nco.v", "../29a-cic/rtl/cic_dec.v", "../26a-fir/rtl/fir_ts.v", "../53a-mlp-mnist/rtl/mlp.v"):
            platform.add_source(str(AQUI.parent / f))
