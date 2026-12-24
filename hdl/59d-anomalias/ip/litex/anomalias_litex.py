"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

59d-anomalias: «Detector de anomalías de un robot» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.anomalias = m = AnomaliasIP(self.platform)
    self.bus.add_slave("anomalias", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class AnomaliasIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_imu = stream.Endpoint([("data", 48)])
        self.source_res = stream.Endpoint([("data", 48)])
        self.source_cls = stream.Endpoint([("data", 32)])
        self.irq = Signal()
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
            i_sink_imu_valid=self.sink_imu.valid, o_sink_imu_ready=self.sink_imu.ready, i_sink_imu_data=self.sink_imu.data,
            o_source_res_valid=self.source_res.valid, i_source_res_ready=self.source_res.ready, o_source_res_data=self.source_res.data,
            o_source_cls_valid=self.source_cls.valid, i_source_cls_ready=self.source_cls.ready, o_source_cls_data=self.source_cls.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("anomalias_wb", **con)
        for f in ("ip/rtl/anomalias_ip.v", "ip/rtl/anomalias_wb.v", "ip/rtl/anomalias_fifo.v", "../40b-kalman/rtl/kalman.v", "../31c-clasificador/rtl/clasificador.v", "rtl/anomalias.v"):
            platform.add_source(str(AQUI.parent / f))
