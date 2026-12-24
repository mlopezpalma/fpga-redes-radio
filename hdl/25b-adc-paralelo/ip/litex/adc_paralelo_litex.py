"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

25b-adc-paralelo: «Interfaz de ADC paralelo» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.adc_paralelo = m = AdcParaleloIP(self.platform)
    self.bus.add_slave("adc_paralelo", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class AdcParaleloIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_muestra = stream.Endpoint([("data", 16)])
        self.source_suma = stream.Endpoint([("data", 16)])
        self.irq = Signal()
        self.d_adc = Signal(12)
        self.otr = Signal(1)
        self.adc_clk = Signal(1)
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
            o_source_muestra_valid=self.source_muestra.valid, i_source_muestra_ready=self.source_muestra.ready, o_source_muestra_data=self.source_muestra.data,
            o_source_suma_valid=self.source_suma.valid, i_source_suma_ready=self.source_suma.ready, o_source_suma_data=self.source_suma.data,
            o_irq=self.irq,
            i_d_adc=self.d_adc,
            i_otr=self.otr,
            o_adc_clk=self.adc_clk,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("adc_paralelo_wb", **con)
        for f in ("ip/rtl/adc_paralelo_ip.v", "ip/rtl/adc_paralelo_wb.v", "ip/rtl/adc_paralelo_fifo.v", "rtl/adc_paralelo.v"):
            platform.add_source(str(AQUI.parent / f))
