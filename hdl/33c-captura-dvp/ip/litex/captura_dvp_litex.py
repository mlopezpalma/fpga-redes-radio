"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

33c-captura-dvp: «Captura del puerto DVP de una cámara» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.captura_dvp = m = CapturaDvpIP(self.platform)
    self.bus.add_slave("captura_dvp", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class CapturaDvpIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_y = stream.Endpoint([("data", 8)])
        self.vsync = Signal(1)
        self.href = Signal(1)
        self.d = Signal(8)
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_pclk=ClockSignal(dominios.get("pclk", cd)), i_pclk_rst=ResetSignal(dominios.get("pclk", cd)),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:2],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
            i_vsync=self.vsync,
            i_href=self.href,
            i_d=self.d,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("captura_dvp_wb", **con)
        for f in ("ip/rtl/captura_dvp_ip.v", "ip/rtl/captura_dvp_wb.v", "ip/rtl/captura_dvp_fifo.v", "rtl/captura.v"):
            platform.add_source(str(AQUI.parent / f))
