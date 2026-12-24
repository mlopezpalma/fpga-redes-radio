"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

30a-i2s: «Maestro I2S estéreo» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.i2s = m = I2sIP(self.platform)
    self.bus.add_slave("i2s", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class I2sIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_tx = stream.Endpoint([("data", 48)])
        self.source_rx = stream.Endpoint([("data", 48)])
        self.irq = Signal()
        self.bclk = Signal(1)
        self.lrck = Signal(1)
        self.sd_out = Signal(1)
        self.sd_in = Signal(1)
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
            i_sink_tx_valid=self.sink_tx.valid, o_sink_tx_ready=self.sink_tx.ready, i_sink_tx_data=self.sink_tx.data,
            o_source_rx_valid=self.source_rx.valid, i_source_rx_ready=self.source_rx.ready, o_source_rx_data=self.source_rx.data,
            o_irq=self.irq,
            o_bclk=self.bclk,
            o_lrck=self.lrck,
            o_sd_out=self.sd_out,
            i_sd_in=self.sd_in,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("i2s_wb", **con)
        for f in ("ip/rtl/i2s_ip.v", "ip/rtl/i2s_wb.v", "ip/rtl/i2s_fifo.v", "rtl/i2s.v"):
            platform.add_source(str(AQUI.parent / f))
