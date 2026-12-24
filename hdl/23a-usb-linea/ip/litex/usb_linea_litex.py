"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

23a-usb-linea: «Línea USB de velocidad completa» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.usb_linea = m = UsbLineaIP(self.platform)
    self.bus.add_slave("usb_linea", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class UsbLineaIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_tx = stream.Endpoint([("data", 8)])
        self.source_rx = stream.Endpoint([("data", 8)])
        self.irq = Signal()
        self.dp_o = Signal(1)
        self.dn_o = Signal(1)
        self.oe = Signal(1)
        self.dp_i = Signal(1)
        self.dn_i = Signal(1)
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
            i_sink_tx_first=self.sink_tx.first, i_sink_tx_last=self.sink_tx.last,
            o_source_rx_valid=self.source_rx.valid, i_source_rx_ready=self.source_rx.ready, o_source_rx_data=self.source_rx.data,
            o_irq=self.irq,
            o_dp_o=self.dp_o,
            o_dn_o=self.dn_o,
            o_oe=self.oe,
            i_dp_i=self.dp_i,
            i_dn_i=self.dn_i,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("usb_linea_wb", **con)
        for f in ("ip/rtl/usb_linea_ip.v", "ip/rtl/usb_linea_wb.v", "ip/rtl/usb_linea_fifo.v", "rtl/usb_linea.v"):
            platform.add_source(str(AQUI.parent / f))
