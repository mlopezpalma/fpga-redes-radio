# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 60a-cfar: componente de Platform Designer (Quartus) para cfar_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME cfar_avalon
set_module_property DISPLAY_NAME {Detector de ocupación CA-CFAR (libro, 60a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL cfar_avalon
add_fileset_file cfar_avalon.v VERILOG PATH ../rtl/cfar_avalon.v TOP_LEVEL_FILE
add_fileset_file cfar_ip.v VERILOG PATH ../rtl/cfar_ip.v
add_fileset_file cfar_fifo.v VERILOG PATH ../rtl/cfar_fifo.v
add_fileset_file cfar.v VERILOG PATH ../../rtl/cfar.v
add_parameter TQ INTEGER 87
set_parameter_property TQ HDL_PARAMETER true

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

add_interface asi_esp avalon_streaming end
set_interface_property asi_esp associatedClock clock
set_interface_property asi_esp associatedReset reset
set_interface_property asi_esp dataBitsPerSymbol 48
set_interface_property asi_esp readyLatency 0
add_interface_port asi_esp asi_esp_data data Input 48
add_interface_port asi_esp asi_esp_valid valid Input 1
add_interface_port asi_esp asi_esp_ready ready Output 1

add_interface aso_det avalon_streaming start
set_interface_property aso_det associatedClock clock
set_interface_property aso_det associatedReset reset
set_interface_property aso_det dataBitsPerSymbol 8
set_interface_property aso_det readyLatency 0
add_interface_port aso_det aso_det_data data Output 8
add_interface_port aso_det aso_det_valid valid Output 1
add_interface_port aso_det aso_det_ready ready Input 1

add_interface aso_ocu avalon_streaming start
set_interface_property aso_ocu associatedClock clock
set_interface_property aso_ocu associatedReset reset
set_interface_property aso_ocu dataBitsPerSymbol 16
set_interface_property aso_ocu readyLatency 0
add_interface_port aso_ocu aso_ocu_data data Output 16
add_interface_port aso_ocu aso_ocu_valid valid Output 1
add_interface_port aso_ocu aso_ocu_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
