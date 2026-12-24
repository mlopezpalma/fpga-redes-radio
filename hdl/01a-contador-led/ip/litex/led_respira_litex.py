"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

01a-contador-led: «LED que parpadea y LED que respira» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.led_respira = m = LedRespiraIP(self.platform)
    self.bus.add_slave("led_respira", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class LedRespiraIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.led_parpadeo = Signal(1)
        self.led_respira = Signal(1)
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
            o_led_parpadeo=self.led_parpadeo,
            o_led_respira=self.led_respira,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("led_respira_wb", **con)
        for f in ("ip/rtl/led_respira_ip.v", "ip/rtl/led_respira_wb.v", "rtl/led_respira.v"):
            platform.add_source(str(AQUI.parent / f))
