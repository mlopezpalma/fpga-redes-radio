"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

35b-rgmii-tx: «Emisor UDP por RGMII» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.udp_rgmii = m = UdpRgmiiIP(self.platform)
    self.bus.add_slave("udp_rgmii", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class UdpRgmiiIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.irq = Signal()
        self.d_sub = Signal(4)
        self.d_baj = Signal(4)
        self.ctl_sub = Signal(1)
        self.ctl_baj = Signal(1)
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
            o_irq=self.irq,
            o_d_sub=self.d_sub,
            o_d_baj=self.d_baj,
            o_ctl_sub=self.ctl_sub,
            o_ctl_baj=self.ctl_baj,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("udp_rgmii_wb", **con)
        for f in ("ip/rtl/udp_rgmii_ip.v", "ip/rtl/udp_rgmii_wb.v", "rtl/udp_rgmii.v", "rtl/rgmii_tx.v", "../35a-udp/rtl/udp_tx.v", "../34c-crc/rtl/crc.v"):
            platform.add_source(str(AQUI.parent / f))
