"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

60a-cfar: «Detector de ocupación CA-CFAR» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.cfar = m = CfarIP(self.platform)
    self.bus.add_slave("cfar", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class CfarIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_esp = stream.Endpoint([("data", 48)])
        self.source_det = stream.Endpoint([("data", 8)])
        self.source_ocu = stream.Endpoint([("data", 16)])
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
            i_sink_esp_valid=self.sink_esp.valid, o_sink_esp_ready=self.sink_esp.ready, i_sink_esp_data=self.sink_esp.data,
            o_source_det_valid=self.source_det.valid, i_source_det_ready=self.source_det.ready, o_source_det_data=self.source_det.data,
            o_source_ocu_valid=self.source_ocu.valid, i_source_ocu_ready=self.source_ocu.ready, o_source_ocu_data=self.source_ocu.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("cfar_wb", **con)
        for f in ("ip/rtl/cfar_ip.v", "ip/rtl/cfar_wb.v", "ip/rtl/cfar_fifo.v", "rtl/cfar.v"):
            platform.add_source(str(AQUI.parent / f))
