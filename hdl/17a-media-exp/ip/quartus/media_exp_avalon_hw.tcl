# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 17a-media-exp: componente de Platform Designer (Quartus) para media_exp_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME media_exp_avalon
set_module_property DISPLAY_NAME {Media exponencial con signo (libro, 17a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL media_exp_avalon
add_fileset_file media_exp_avalon.v VERILOG PATH ../rtl/media_exp_avalon.v TOP_LEVEL_FILE
add_fileset_file media_exp_ip.v VERILOG PATH ../rtl/media_exp_ip.v
add_fileset_file media_exp_fifo.v VERILOG PATH ../rtl/media_exp_fifo.v
add_fileset_file media_exp.v VERILOG PATH ../../rtl/media_exp.v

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
add_interface_port aso_y aso_y_startofpacket startofpacket Output 1
add_interface_port aso_y aso_y_endofpacket endofpacket Output 1
