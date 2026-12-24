"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

37b-viterbi: «Decodificador de Viterbi K = 7» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.viterbi = m = ViterbiIP(self.platform)
    self.bus.add_slave("viterbi", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class ViterbiIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_sim = stream.Endpoint([("data", 8)])
        self.source_bits = stream.Endpoint([("data", 16)])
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
            i_sink_sim_valid=self.sink_sim.valid, o_sink_sim_ready=self.sink_sim.ready, i_sink_sim_data=self.sink_sim.data,
            o_source_bits_valid=self.source_bits.valid, i_source_bits_ready=self.source_bits.ready, o_source_bits_data=self.source_bits.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("viterbi_wb", **con)
        for f in ("ip/rtl/viterbi_ip.v", "ip/rtl/viterbi_wb.v", "ip/rtl/viterbi_fifo.v", "rtl/viterbi.v"):
            platform.add_source(str(AQUI.parent / f))
