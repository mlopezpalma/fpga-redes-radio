"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

36a-8b10b: «Codificador y decodificador 8b/10b» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.c8b10b = m = C8b10bIP(self.platform)
    self.bus.add_slave("c8b10b", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class C8b10bIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_cod_ent = stream.Endpoint([("data", 8)])
        self.sink_dec_ent = stream.Endpoint([("data", 16)])
        self.source_cod = stream.Endpoint([("data", 16)])
        self.source_dec = stream.Endpoint([("data", 16)])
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
            i_sink_cod_ent_valid=self.sink_cod_ent.valid, o_sink_cod_ent_ready=self.sink_cod_ent.ready, i_sink_cod_ent_data=self.sink_cod_ent.data,
            i_sink_dec_ent_valid=self.sink_dec_ent.valid, o_sink_dec_ent_ready=self.sink_dec_ent.ready, i_sink_dec_ent_data=self.sink_dec_ent.data,
            o_source_cod_valid=self.source_cod.valid, i_source_cod_ready=self.source_cod.ready, o_source_cod_data=self.source_cod.data,
            o_source_dec_valid=self.source_dec.valid, i_source_dec_ready=self.source_dec.ready, o_source_dec_data=self.source_dec.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("c8b10b_wb", **con)
        for f in ("ip/rtl/c8b10b_ip.v", "ip/rtl/c8b10b_wb.v", "ip/rtl/c8b10b_fifo.v", "rtl/c8b10b.v"):
            platform.add_source(str(AQUI.parent / f))
