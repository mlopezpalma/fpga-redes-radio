"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

41b-estereo-axis: «Acelerador estéreo con AXI» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.estereo_axis = m = EstereoAxisIP(self.platform)
    self.bus.add_slave("estereo_axis", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class EstereoAxisIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_par = stream.Endpoint([("data", 16)])
        self.source_disp = stream.Endpoint([("data", 16)])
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
            i_sink_par_valid=self.sink_par.valid, o_sink_par_ready=self.sink_par.ready, i_sink_par_data=self.sink_par.data,
            i_sink_par_first=self.sink_par.first, i_sink_par_last=self.sink_par.last,
            o_source_disp_valid=self.source_disp.valid, i_source_disp_ready=self.source_disp.ready, o_source_disp_data=self.source_disp.data,
            o_source_disp_first=self.source_disp.first, o_source_disp_last=self.source_disp.last,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("estereo_axis_wb", **con)
        for f in ("ip/rtl/estereo_axis_ip.v", "ip/rtl/estereo_axis_wb.v", "ip/rtl/estereo_axis_puente.v", "../33a-sobel/rtl/ventana3x3.v", "../41a-estereo-sad/rtl/estereo_sad.v", "rtl/estereo_axis.v"):
            platform.add_source(str(AQUI.parent / f))
