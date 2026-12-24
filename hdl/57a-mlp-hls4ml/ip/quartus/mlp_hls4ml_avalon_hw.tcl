# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 57a-mlp-hls4ml: componente de Platform Designer (Quartus) para mlp_hls4ml_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME mlp_hls4ml_avalon
set_module_property DISPLAY_NAME {Red densa 64-16-10 de hls4ml (libro, 57a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL mlp_hls4ml_avalon
add_fileset_file mlp_hls4ml_avalon.v VERILOG PATH ../rtl/mlp_hls4ml_avalon.v TOP_LEVEL_FILE
add_fileset_file mlp_hls4ml_ip.v VERILOG PATH ../rtl/mlp_hls4ml_ip.v
add_fileset_file mlp_hls4ml_fifo.v VERILOG PATH ../rtl/mlp_hls4ml_fifo.v
add_fileset_file myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s.v VERILOG PATH ../../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s.v
add_fileset_file myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s_w2_72_ROM_bkb.v VERILOG PATH ../../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s_w2_72_ROM_bkb.v
add_fileset_file myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s.v VERILOG PATH ../../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s.v
add_fileset_file myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s_w4_71_ROM_cud.v VERILOG PATH ../../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s_w4_71_ROM_cud.v
add_fileset_file myproject_fifo_w20_d2_S.v VERILOG PATH ../../rtl/hls/myproject_fifo_w20_d2_S.v
add_fileset_file myproject_fifo_w8_d2_S.v VERILOG PATH ../../rtl/hls/myproject_fifo_w8_d2_S.v
add_fileset_file myproject_mac_muladd_6ns_5ns_13s_14_1_1.v VERILOG PATH ../../rtl/hls/myproject_mac_muladd_6ns_5ns_13s_14_1_1.v
add_fileset_file myproject_mac_muladd_8ns_6s_16s_17_1_1.v VERILOG PATH ../../rtl/hls/myproject_mac_muladd_8ns_6s_16s_17_1_1.v
add_fileset_file myproject_mac_muladd_8s_5ns_13s_14_1_1.v VERILOG PATH ../../rtl/hls/myproject_mac_muladd_8s_5ns_13s_14_1_1.v
add_fileset_file myproject_mac_muladd_8s_8ns_16s_17_1_1.v VERILOG PATH ../../rtl/hls/myproject_mac_muladd_8s_8ns_16s_17_1_1.v
add_fileset_file myproject_mul_8s_5ns_13_1_1.v VERILOG PATH ../../rtl/hls/myproject_mul_8s_5ns_13_1_1.v
add_fileset_file myproject_mul_8s_8ns_16_1_1.v VERILOG PATH ../../rtl/hls/myproject_mul_8s_8ns_16_1_1.v
add_fileset_file myproject_partselect_5ns_320ns_64ns_5_1_1.v VERILOG PATH ../../rtl/hls/myproject_partselect_5ns_320ns_64ns_5_1_1.v
add_fileset_file myproject_relu_ap_fixed_20_11_5_3_0_ap_ufixed_8_4_5_0_0_relu_config3_s.v VERILOG PATH ../../rtl/hls/myproject_relu_ap_fixed_20_11_5_3_0_ap_ufixed_8_4_5_0_0_relu_config3_s.v
add_fileset_file myproject_sparsemux_17_3_8_1_1.v VERILOG PATH ../../rtl/hls/myproject_sparsemux_17_3_8_1_1.v
add_fileset_file myproject.v VERILOG PATH ../../rtl/hls/myproject.v
add_fileset_file mlp_hls4ml.v VERILOG PATH ../../rtl/mlp_hls4ml.v
add_fileset_file rom0.hex OTHER PATH ../../rtl/rom0.hex
add_fileset_file rom1.hex OTHER PATH ../../rtl/rom1.hex

add_interface clock clock end
add_interface_port clock clk clk Input 1
add_interface reset reset end
set_interface_property reset associatedClock clock
set_interface_property reset synchronousEdges BOTH
add_interface_port reset reset reset Input 1

add_interface avs avalon end
set_interface_property avs addressUnits WORDS
set_interface_property avs associatedClock clock
set_interface_property avs associatedReset reset
set_interface_property avs readLatency 1
set_interface_property avs readWaitTime 0
set_interface_property avs writeWaitTime 0
set_interface_property avs maximumPendingReadTransactions 0
add_interface_port avs avs_address address Input 3
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32

add_interface asi_x avalon_streaming end
set_interface_property asi_x associatedClock clock
set_interface_property asi_x associatedReset reset
set_interface_property asi_x dataBitsPerSymbol 320
set_interface_property asi_x readyLatency 0
add_interface_port asi_x asi_x_data data Input 320
add_interface_port asi_x asi_x_valid valid Input 1
add_interface_port asi_x asi_x_ready ready Output 1

add_interface aso_z avalon_streaming start
set_interface_property aso_z associatedClock clock
set_interface_property aso_z associatedReset reset
set_interface_property aso_z dataBitsPerSymbol 216
set_interface_property aso_z readyLatency 0
add_interface_port aso_z aso_z_data data Output 216
add_interface_port aso_z aso_z_valid valid Output 1
add_interface_port aso_z aso_z_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
