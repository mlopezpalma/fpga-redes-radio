"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

48a-ofdm: «Modulador OFDM de 64 subportadoras» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.ofdm_tx = m = OfdmTxIP(self.platform)
    self.bus.add_slave("ofdm_tx", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class OfdmTxIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_d = stream.Endpoint([("data", 8)])
        self.source_x = stream.Endpoint([("data", 32)])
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
            i_sink_d_valid=self.sink_d.valid, o_sink_d_ready=self.sink_d.ready, i_sink_d_data=self.sink_d.data,
            o_source_x_valid=self.source_x.valid, i_source_x_ready=self.source_x.ready, o_source_x_data=self.source_x.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("ofdm_tx_wb", **con)
        for f in ("ip/rtl/ofdm_tx_ip.v", "ip/rtl/ofdm_tx_wb.v", "ip/rtl/ofdm_tx_fifo.v", "../28a-fft/rtl/fft.v", "../28a-fft/rtl/ifft64.v", "rtl/ofdm_tx.v"):
            platform.add_source(str(AQUI.parent / f))
