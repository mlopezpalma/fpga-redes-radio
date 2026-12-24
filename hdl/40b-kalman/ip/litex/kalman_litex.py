"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

40b-kalman: «Filtro de Kalman de inclinación con sesgo» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.kalman = m = KalmanIP(self.platform)
    self.bus.add_slave("kalman", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class KalmanIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_wz = stream.Endpoint([("data", 48)])
        self.source_est = stream.Endpoint([("data", 64)])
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
            i_sink_wz_valid=self.sink_wz.valid, o_sink_wz_ready=self.sink_wz.ready, i_sink_wz_data=self.sink_wz.data,
            o_source_est_valid=self.source_est.valid, i_source_est_ready=self.source_est.ready, o_source_est_data=self.source_est.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("kalman_wb", **con)
        for f in ("ip/rtl/kalman_ip.v", "ip/rtl/kalman_wb.v", "ip/rtl/kalman_fifo.v", "rtl/kalman.v"):
            platform.add_source(str(AQUI.parent / f))
