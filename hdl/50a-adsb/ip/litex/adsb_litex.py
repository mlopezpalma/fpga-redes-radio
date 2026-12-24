"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

50a-adsb: «Receptor Mode S / ADS-B» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.adsb = m = AdsbIP(self.platform)
    self.bus.add_slave("adsb", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class AdsbIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_iq = stream.Endpoint([("data", 24)])
        self.source_msg = stream.Endpoint([("data", 144)])
        self.irq = Signal()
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
            i_sink_iq_valid=self.sink_iq.valid, o_sink_iq_ready=self.sink_iq.ready, i_sink_iq_data=self.sink_iq.data,
            o_source_msg_valid=self.source_msg.valid, i_source_msg_ready=self.source_msg.ready, o_source_msg_data=self.source_msg.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("adsb_wb", **con)
        for f in ("ip/rtl/adsb_ip.v", "ip/rtl/adsb_wb.v", "ip/rtl/adsb_fifo.v", "rtl/adsb.v", "../34c-crc/rtl/crc.v"):
            platform.add_source(str(AQUI.parent / f))
