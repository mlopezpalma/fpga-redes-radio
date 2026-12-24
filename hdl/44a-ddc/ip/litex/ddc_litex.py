"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

44a-ddc: «Receptor digital DDC» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.ddc = m = DdcIP(self.platform)
    self.bus.add_slave("ddc", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class DdcIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_y = stream.Endpoint([("data", 40)])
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
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
            i_x=self.x,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("ddc_wb", **con)
        for f in ("ip/rtl/ddc_ip.v", "ip/rtl/ddc_wb.v", "ip/rtl/ddc_fifo.v", "rtl/ddc.v", "../43a-nco/rtl/nco.v", "../29a-cic/rtl/cic_dec.v", "../26a-fir/rtl/fir_ts.v"):
            platform.add_source(str(AQUI.parent / f))
