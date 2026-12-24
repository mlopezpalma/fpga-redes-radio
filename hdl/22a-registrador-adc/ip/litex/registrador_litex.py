"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

22a-registrador-adc: «Registrador de un ADC SPI» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.registrador = m = RegistradorIP(self.platform)
    self.bus.add_slave("registrador", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class RegistradorIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_m_axis = stream.Endpoint([("data", 16)])
        self.irq = Signal()
        self.adc_cs_n = Signal(1)
        self.adc_sclk = Signal(1)
        self.adc_sdo = Signal(1)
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
            o_source_m_axis_valid=self.source_m_axis.valid, i_source_m_axis_ready=self.source_m_axis.ready, o_source_m_axis_data=self.source_m_axis.data,
            o_source_m_axis_first=self.source_m_axis.first, o_source_m_axis_last=self.source_m_axis.last,
            o_irq=self.irq,
            o_adc_cs_n=self.adc_cs_n,
            o_adc_sclk=self.adc_sclk,
            i_adc_sdo=self.adc_sdo,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("registrador_wb", **con)
        for f in ("ip/rtl/registrador_ip.v", "ip/rtl/registrador_wb.v", "ip/rtl/registrador_puente.v", "rtl/captura_regs.v", "rtl/captura_spi.v", "rtl/captura_adc.v"):
            platform.add_source(str(AQUI.parent / f))
