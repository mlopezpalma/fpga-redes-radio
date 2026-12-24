"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

36c-prbs: «Generador y comprobador PRBS7» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.prbs = m = PrbsIP(self.platform)
    self.bus.add_slave("prbs", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class PrbsIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_chk = stream.Endpoint([("data", 16)])
        self.gen = Signal(10)
        self.err_pal = Signal(10)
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
            i_sink_chk_valid=self.sink_chk.valid, o_sink_chk_ready=self.sink_chk.ready, i_sink_chk_data=self.sink_chk.data,
            o_gen=self.gen,
            o_err_pal=self.err_pal,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("prbs_wb", **con)
        for f in ("ip/rtl/prbs_ip.v", "ip/rtl/prbs_wb.v", "rtl/prbs.v"):
            platform.add_source(str(AQUI.parent / f))
