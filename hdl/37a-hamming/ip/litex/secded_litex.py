"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

37a-hamming: «Codificador y decodificador SECDED (72,64)» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.secded = m = SecdedIP(self.platform)
    self.bus.add_slave("secded", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class SecdedIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_cod = stream.Endpoint([("data", 64)])
        self.sink_rec = stream.Endpoint([("data", 72)])
        self.source_pal = stream.Endpoint([("data", 72)])
        self.source_dec = stream.Endpoint([("data", 64)])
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
            i_sink_cod_valid=self.sink_cod.valid, o_sink_cod_ready=self.sink_cod.ready, i_sink_cod_data=self.sink_cod.data,
            i_sink_rec_valid=self.sink_rec.valid, o_sink_rec_ready=self.sink_rec.ready, i_sink_rec_data=self.sink_rec.data,
            o_source_pal_valid=self.source_pal.valid, i_source_pal_ready=self.source_pal.ready, o_source_pal_data=self.source_pal.data,
            o_source_dec_valid=self.source_dec.valid, i_source_dec_ready=self.source_dec.ready, o_source_dec_data=self.source_dec.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("secded_wb", **con)
        for f in ("ip/rtl/secded_ip.v", "ip/rtl/secded_wb.v", "ip/rtl/secded_fifo.v", "rtl/secded.v"):
            platform.add_source(str(AQUI.parent / f))
