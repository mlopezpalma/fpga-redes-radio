"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

49b-rx-axis: «Ruta de recepción del AD9361 al DMA» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.rx_axis = m = RxAxisIP(self.platform)
    self.bus.add_slave("rx_axis", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class RxAxisIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_iq = stream.Endpoint([("data", 32)])
        self.d_r = Signal(6)
        self.d_f = Signal(6)
        self.fr_r = Signal(1)
        self.fr_f = Signal(1)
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
            o_source_iq_valid=self.source_iq.valid, i_source_iq_ready=self.source_iq.ready, o_source_iq_data=self.source_iq.data,
            o_source_iq_first=self.source_iq.first, o_source_iq_last=self.source_iq.last,
            i_d_r=self.d_r,
            i_d_f=self.d_f,
            i_fr_r=self.fr_r,
            i_fr_f=self.fr_f,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("rx_axis_wb", **con)
        for f in ("ip/rtl/rx_axis_ip.v", "ip/rtl/rx_axis_wb.v", "rtl/rx_axis.v", "../49a-lvds-iq/rtl/lvds_iq.v", "../29a-cic/rtl/cic_dec.v"):
            platform.add_source(str(AQUI.parent / f))
