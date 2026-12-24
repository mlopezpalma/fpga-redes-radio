"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

11a-fir-hls: «FIR de 16 tomas (Vitis HLS)» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.fir_hls = m = FirHlsIP(self.platform)
    self.bus.add_slave("fir_hls", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class FirHlsIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_x = stream.Endpoint([("data", 16)])
        self.source_y = stream.Endpoint([("data", 16)])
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
            i_sink_x_valid=self.sink_x.valid, o_sink_x_ready=self.sink_x.ready, i_sink_x_data=self.sink_x.data,
            o_source_y_valid=self.source_y.valid, i_source_y_ready=self.source_y.ready, o_source_y_data=self.source_y.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("fir_hls_wb", **con)
        for f in ("ip/rtl/fir_hls_ip.v", "ip/rtl/fir_hls_wb.v", "ip/rtl/fir_hls_puente.v", "ip/hls/verilog/fir_hls_hls.v", "ip/hls/verilog/fir_hls_hls_am_addmul_16s_16s_7s_23_4_1.v", "ip/hls/verilog/fir_hls_hls_ama_addmuladd_16s_16s_13ns_30s_31_4_1.v", "ip/hls/verilog/fir_hls_hls_control_s_axi.v", "ip/hls/verilog/fir_hls_hls_fir.v", "ip/hls/verilog/fir_hls_hls_mac_muladd_16s_10ns_26s_26_4_1.v", "ip/hls/verilog/fir_hls_hls_mac_muladd_16s_10s_26s_26_4_1.v", "ip/hls/verilog/fir_hls_hls_mac_muladd_16s_12ns_30s_30_4_1.v", "ip/hls/verilog/fir_hls_hls_mac_muladd_16s_9s_26s_26_4_1.v", "ip/hls/verilog/fir_hls_hls_mul_16s_10s_26_1_1.v", "ip/hls/verilog/fir_hls_hls_mul_16s_11ns_26_1_1.v", "ip/hls/verilog/fir_hls_hls_mul_16s_14ns_30_1_1.v", "ip/hls/verilog/fir_hls_hls_regslice_both.v"):
            platform.add_source(str(AQUI.parent / f))
