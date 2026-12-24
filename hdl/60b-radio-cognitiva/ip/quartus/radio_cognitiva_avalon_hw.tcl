# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 60b-radio-cognitiva: componente de Platform Designer (Quartus) para radio_cognitiva_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME radio_cognitiva_avalon
set_module_property DISPLAY_NAME {Radio cognitiva (libro, 60b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL radio_cognitiva_avalon
add_fileset_file radio_cognitiva_avalon.v VERILOG PATH ../rtl/radio_cognitiva_avalon.v TOP_LEVEL_FILE
add_fileset_file radio_cognitiva_ip.v VERILOG PATH ../rtl/radio_cognitiva_ip.v
add_fileset_file radio_cognitiva_fifo.v VERILOG PATH ../rtl/radio_cognitiva_fifo.v
add_fileset_file radio_cognitiva.v VERILOG PATH ../../rtl/radio_cognitiva.v
add_fileset_file rasgos.v VERILOG PATH ../../rtl/rasgos.v
add_fileset_file espectrometro.v VERILOG PATH ../../../../soluciones/28-e10-espectrometro/rtl/espectrometro.v
add_fileset_file fft.v VERILOG PATH ../../../28a-fft/rtl/fft.v
add_fileset_file cfar.v VERILOG PATH ../../../60a-cfar/rtl/cfar.v
add_fileset_file ddc.v VERILOG PATH ../../../44a-ddc/rtl/ddc.v
add_fileset_file nco.v VERILOG PATH ../../../43a-nco/rtl/nco.v
add_fileset_file cic_dec.v VERILOG PATH ../../../29a-cic/rtl/cic_dec.v
add_fileset_file fir_ts.v VERILOG PATH ../../../26a-fir/rtl/fir_ts.v
add_fileset_file mlp.v VERILOG PATH ../../../53a-mlp-mnist/rtl/mlp.v
add_fileset_file b1.hex OTHER PATH ../../rtl/b1.hex
add_fileset_file b2.hex OTHER PATH ../../rtl/b2.hex
add_fileset_file w1.hex OTHER PATH ../../rtl/w1.hex
add_fileset_file w2.hex OTHER PATH ../../rtl/w2.hex
add_fileset_file red.vh OTHER PATH ../../rtl/red.vh
add_fileset_file ddc_comp.hex OTHER PATH ../../rtl/ddc_comp.hex
add_fileset_file tabla_cuarto.hex OTHER PATH ../../rtl/tabla_cuarto.hex
add_fileset_file w8.hex OTHER PATH ../../rtl/w8.hex
add_fileset_file w16.hex OTHER PATH ../../rtl/w16.hex
add_fileset_file w32.hex OTHER PATH ../../rtl/w32.hex
add_fileset_file w64.hex OTHER PATH ../../rtl/w64.hex
add_fileset_file w128.hex OTHER PATH ../../rtl/w128.hex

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
add_interface_port avs avs_address address Input 2
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32

add_interface aso_ocu avalon_streaming start
set_interface_property aso_ocu associatedClock clock
set_interface_property aso_ocu associatedReset reset
set_interface_property aso_ocu dataBitsPerSymbol 16
set_interface_property aso_ocu readyLatency 0
add_interface_port aso_ocu aso_ocu_data data Output 16
add_interface_port aso_ocu aso_ocu_valid valid Output 1
add_interface_port aso_ocu aso_ocu_ready ready Input 1

add_interface aso_cls avalon_streaming start
set_interface_property aso_cls associatedClock clock
set_interface_property aso_cls associatedReset reset
set_interface_property aso_cls dataBitsPerSymbol 128
set_interface_property aso_cls readyLatency 0
add_interface_port aso_cls aso_cls_data data Output 128
add_interface_port aso_cls aso_cls_valid valid Output 1
add_interface_port aso_cls aso_cls_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface x conduit end
add_interface_port x coe_x x Input 12
