"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

45b-fm: «Discriminador de FM por arcotangente» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.fm_discriminador = m = FmDiscriminadorIP(self.platform)
    self.bus.add_slave("fm_discriminador", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class FmDiscriminadorIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_iq = stream.Endpoint([("data", 32)])
        self.source_a = stream.Endpoint([("data", 32)])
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
            i_sink_iq_valid=self.sink_iq.valid, o_sink_iq_ready=self.sink_iq.ready, i_sink_iq_data=self.sink_iq.data,
            o_source_a_valid=self.source_a.valid, i_source_a_ready=self.source_a.ready, o_source_a_data=self.source_a.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("fm_discriminador_wb", **con)
        for f in ("ip/rtl/fm_discriminador_ip.v", "ip/rtl/fm_discriminador_wb.v", "ip/rtl/fm_discriminador_fifo.v", "../../soluciones/43-e10-cordic-vector/rtl/cordic_vector.v", "rtl/fm_discriminador.v"):
            platform.add_source(str(AQUI.parent / f))
