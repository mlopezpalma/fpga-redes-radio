# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 02a-mac: componente de Platform Designer (Quartus) para mac_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME mac_avalon
set_module_property DISPLAY_NAME {Multiplicador-acumulador de 16 × 16 bits (libro, 02a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL mac_avalon
add_fileset_file mac_avalon.v VERILOG PATH ../rtl/mac_avalon.v TOP_LEVEL_FILE
add_fileset_file mac_ip.v VERILOG PATH ../rtl/mac_ip.v
add_fileset_file mac_fifo.v VERILOG PATH ../rtl/mac_fifo.v
add_fileset_file mac.v VERILOG PATH ../../rtl/mac.v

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

add_interface asi_ab avalon_streaming end
set_interface_property asi_ab associatedClock clock
set_interface_property asi_ab associatedReset reset
set_interface_property asi_ab dataBitsPerSymbol 32
set_interface_property asi_ab readyLatency 0
add_interface_port asi_ab asi_ab_data data Input 32
add_interface_port asi_ab asi_ab_valid valid Input 1
add_interface_port asi_ab asi_ab_ready ready Output 1
add_interface_port asi_ab asi_ab_channel channel Input 1

add_interface aso_acc avalon_streaming start
set_interface_property aso_acc associatedClock clock
set_interface_property aso_acc associatedReset reset
set_interface_property aso_acc dataBitsPerSymbol 40
set_interface_property aso_acc readyLatency 0
add_interface_port aso_acc aso_acc_data data Output 40
add_interface_port aso_acc aso_acc_valid valid Output 1
add_interface_port aso_acc aso_acc_ready ready Input 1
