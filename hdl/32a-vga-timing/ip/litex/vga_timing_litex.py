"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

32a-vga-timing: «Temporización de vídeo VGA» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.vga_timing = m = VgaTimingIP(self.platform)
    self.bus.add_slave("vga_timing", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class VgaTimingIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.hsync = Signal(1)
        self.vsync = Signal(1)
        self.de = Signal(1)
        self.x = Signal(12)
        self.y = Signal(12)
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
            o_hsync=self.hsync,
            o_vsync=self.vsync,
            o_de=self.de,
            o_x=self.x,
            o_y=self.y,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("vga_timing_wb", **con)
        for f in ("ip/rtl/vga_timing_ip.v", "ip/rtl/vga_timing_wb.v", "rtl/vga_timing.v"):
            platform.add_source(str(AQUI.parent / f))
