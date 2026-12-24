"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

41a-estereo-sad: «Estéreo por SAD de 3 × 3 y 16 disparidades» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.estereo_sad = m = EstereoSadIP(self.platform)
    self.bus.add_slave("estereo_sad", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class EstereoSadIP(Module):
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
            i_wb_adr_i=b.adr[:2],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
            i_sink_par_valid=self.sink_par.valid, o_sink_par_ready=self.sink_par.ready, i_sink_par_data=self.sink_par.data,
            o_source_disp_valid=self.source_disp.valid, i_source_disp_ready=self.source_disp.ready, o_source_disp_data=self.source_disp.data,
            o_source_disp_first=self.source_disp.first, o_source_disp_last=self.source_disp.last,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("estereo_sad_wb", **con)
        for f in ("ip/rtl/estereo_sad_ip.v", "ip/rtl/estereo_sad_wb.v", "ip/rtl/estereo_sad_fifo.v", "../33a-sobel/rtl/ventana3x3.v", "rtl/estereo_sad.v"):
            platform.add_source(str(AQUI.parent / f))
