# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 40a-complementario: componente de Platform Designer (Quartus) para complementario_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME complementario_avalon
set_module_property DISPLAY_NAME {Filtro complementario de inclinación (libro, 40a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL complementario_avalon
add_fileset_file complementario_avalon.v VERILOG PATH ../rtl/complementario_avalon.v TOP_LEVEL_FILE
add_fileset_file complementario_ip.v VERILOG PATH ../rtl/complementario_ip.v
add_fileset_file complementario_fifo.v VERILOG PATH ../rtl/complementario_fifo.v
add_fileset_file complementario.v VERILOG PATH ../../rtl/complementario.v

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

add_interface asi_wz avalon_streaming end
set_interface_property asi_wz associatedClock clock
set_interface_property asi_wz associatedReset reset
set_interface_property asi_wz dataBitsPerSymbol 48
set_interface_property asi_wz readyLatency 0
add_interface_port asi_wz asi_wz_data data Input 48
add_interface_port asi_wz asi_wz_valid valid Input 1
add_interface_port asi_wz asi_wz_ready ready Output 1

add_interface aso_theta avalon_streaming start
set_interface_property aso_theta associatedClock clock
set_interface_property aso_theta associatedReset reset
set_interface_property aso_theta dataBitsPerSymbol 32
set_interface_property aso_theta readyLatency 0
add_interface_port aso_theta aso_theta_data data Output 32
add_interface_port aso_theta aso_theta_valid valid Output 1
add_interface_port aso_theta aso_theta_ready ready Input 1
