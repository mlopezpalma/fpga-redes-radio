"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

06a-barrido: «Barrido de LED con pausa» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.barrido = m = BarridoIP(self.platform)
    self.bus.add_slave("barrido", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class BarridoIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.boton = Signal(1)
        self.led = Signal(6)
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
            i_boton=self.boton,
            o_led=self.led,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("barrido_wb", **con)
        for f in ("ip/rtl/barrido_ip.v", "ip/rtl/barrido_wb.v", "rtl/barrido.v"):
            platform.add_source(str(AQUI.parent / f))
