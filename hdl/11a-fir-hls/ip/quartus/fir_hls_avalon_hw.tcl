# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 11a-fir-hls: componente de Platform Designer (Quartus) para fir_hls_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME fir_hls_avalon
set_module_property DISPLAY_NAME {FIR de 16 tomas (Vitis HLS) (libro, 11a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL fir_hls_avalon
add_fileset_file fir_hls_avalon.v VERILOG PATH ../rtl/fir_hls_avalon.v TOP_LEVEL_FILE
add_fileset_file fir_hls_ip.v VERILOG PATH ../rtl/fir_hls_ip.v
add_fileset_file fir_hls_puente.v VERILOG PATH ../rtl/fir_hls_puente.v
add_fileset_file fir_hls_hls.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls.v
add_fileset_file fir_hls_hls_am_addmul_16s_16s_7s_23_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_am_addmul_16s_16s_7s_23_4_1.v
add_fileset_file fir_hls_hls_ama_addmuladd_16s_16s_13ns_30s_31_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_ama_addmuladd_16s_16s_13ns_30s_31_4_1.v
add_fileset_file fir_hls_hls_control_s_axi.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_control_s_axi.v
add_fileset_file fir_hls_hls_fir.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_fir.v
add_fileset_file fir_hls_hls_mac_muladd_16s_10ns_26s_26_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mac_muladd_16s_10ns_26s_26_4_1.v
add_fileset_file fir_hls_hls_mac_muladd_16s_10s_26s_26_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mac_muladd_16s_10s_26s_26_4_1.v
add_fileset_file fir_hls_hls_mac_muladd_16s_12ns_30s_30_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mac_muladd_16s_12ns_30s_30_4_1.v
add_fileset_file fir_hls_hls_mac_muladd_16s_9s_26s_26_4_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mac_muladd_16s_9s_26s_26_4_1.v
add_fileset_file fir_hls_hls_mul_16s_10s_26_1_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mul_16s_10s_26_1_1.v
add_fileset_file fir_hls_hls_mul_16s_11ns_26_1_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mul_16s_11ns_26_1_1.v
add_fileset_file fir_hls_hls_mul_16s_14ns_30_1_1.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_mul_16s_14ns_30_1_1.v
add_fileset_file fir_hls_hls_regslice_both.v VERILOG PATH ../../ip/hls/verilog/fir_hls_hls_regslice_both.v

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
set_interface_property avs readLatency 0
set_interface_property avs readWaitTime 0
set_interface_property avs writeWaitTime 0
set_interface_property avs maximumPendingReadTransactions 0
add_interface_port avs avs_address address Input 2
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32
add_interface_port avs avs_waitrequest waitrequest Output 1

add_interface asi_x avalon_streaming end
set_interface_property asi_x associatedClock clock
set_interface_property asi_x associatedReset reset
set_interface_property asi_x dataBitsPerSymbol 16
set_interface_property asi_x readyLatency 0
add_interface_port asi_x asi_x_data data Input 16
add_interface_port asi_x asi_x_valid valid Input 1
add_interface_port asi_x asi_x_ready ready Output 1

add_interface aso_y avalon_streaming start
set_interface_property aso_y associatedClock clock
set_interface_property aso_y associatedReset reset
set_interface_property aso_y dataBitsPerSymbol 16
set_interface_property aso_y readyLatency 0
add_interface_port aso_y aso_y_data data Output 16
add_interface_port aso_y aso_y_valid valid Output 1
add_interface_port aso_y aso_y_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
