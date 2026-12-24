"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

38a-cuadratura: «Decodificador de encoder en cuadratura» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.cuadratura = m = CuadraturaIP(self.platform)
    self.bus.add_slave("cuadratura", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class CuadraturaIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_v = stream.Endpoint([("data", 40)])
        self.a = Signal(1)
        self.b = Signal(1)
        self.muestra = Signal(1)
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
            o_source_v_valid=self.source_v.valid, i_source_v_ready=self.source_v.ready, o_source_v_data=self.source_v.data,
            i_a=self.a,
            i_b=self.b,
            i_muestra=self.muestra,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("cuadratura_wb", **con)
        for f in ("ip/rtl/cuadratura_ip.v", "ip/rtl/cuadratura_wb.v", "ip/rtl/cuadratura_fifo.v", "rtl/cuadratura.v"):
            platform.add_source(str(AQUI.parent / f))
