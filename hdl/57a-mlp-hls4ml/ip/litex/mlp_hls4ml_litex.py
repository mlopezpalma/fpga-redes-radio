"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

57a-mlp-hls4ml: «Red densa 64-16-10 de hls4ml» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.mlp_hls4ml = m = MlpHls4mlIP(self.platform)
    self.bus.add_slave("mlp_hls4ml", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class MlpHls4mlIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_x = stream.Endpoint([("data", 320)])
        self.source_z = stream.Endpoint([("data", 216)])
        self.irq = Signal()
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
            i_sink_x_valid=self.sink_x.valid, o_sink_x_ready=self.sink_x.ready, i_sink_x_data=self.sink_x.data,
            o_source_z_valid=self.source_z.valid, i_source_z_ready=self.source_z.ready, o_source_z_data=self.source_z.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("mlp_hls4ml_wb", **con)
        for f in ("ip/rtl/mlp_hls4ml_ip.v", "ip/rtl/mlp_hls4ml_wb.v", "ip/rtl/mlp_hls4ml_fifo.v", "rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s.v", "rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s_w2_72_ROM_bkb.v", "rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s.v", "rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s_w4_71_ROM_cud.v", "rtl/hls/myproject_fifo_w20_d2_S.v", "rtl/hls/myproject_fifo_w8_d2_S.v", "rtl/hls/myproject_mac_muladd_6ns_5ns_13s_14_1_1.v", "rtl/hls/myproject_mac_muladd_8ns_6s_16s_17_1_1.v", "rtl/hls/myproject_mac_muladd_8s_5ns_13s_14_1_1.v", "rtl/hls/myproject_mac_muladd_8s_8ns_16s_17_1_1.v", "rtl/hls/myproject_mul_8s_5ns_13_1_1.v", "rtl/hls/myproject_mul_8s_8ns_16_1_1.v", "rtl/hls/myproject_partselect_5ns_320ns_64ns_5_1_1.v", "rtl/hls/myproject_relu_ap_fixed_20_11_5_3_0_ap_ufixed_8_4_5_0_0_relu_config3_s.v", "rtl/hls/myproject_sparsemux_17_3_8_1_1.v", "rtl/hls/myproject.v", "rtl/mlp_hls4ml.v"):
            platform.add_source(str(AQUI.parent / f))
