# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 58a-mac-doble: componente de Platform Designer (Quartus) para mac_doble_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME mac_doble_avalon
set_module_property DISPLAY_NAME {Dos productos escalares INT8 con un multiplicador (libro, 58a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL mac_doble_avalon
add_fileset_file mac_doble_avalon.v VERILOG PATH ../rtl/mac_doble_avalon.v TOP_LEVEL_FILE
add_fileset_file mac_doble_ip.v VERILOG PATH ../rtl/mac_doble_ip.v
add_fileset_file mac_doble_fifo.v VERILOG PATH ../rtl/mac_doble_fifo.v
add_fileset_file mac_doble.v VERILOG PATH ../../rtl/mac_doble.v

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

add_interface asi_trio avalon_streaming end
set_interface_property asi_trio associatedClock clock
set_interface_property asi_trio associatedReset reset
set_interface_property asi_trio dataBitsPerSymbol 24
set_interface_property asi_trio readyLatency 0
add_interface_port asi_trio asi_trio_data data Input 24
add_interface_port asi_trio asi_trio_valid valid Input 1
add_interface_port asi_trio asi_trio_ready ready Output 1
add_interface_port asi_trio asi_trio_startofpacket startofpacket Input 1
add_interface_port asi_trio asi_trio_endofpacket endofpacket Input 1
add_interface_port asi_trio asi_trio_channel channel Input 1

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
