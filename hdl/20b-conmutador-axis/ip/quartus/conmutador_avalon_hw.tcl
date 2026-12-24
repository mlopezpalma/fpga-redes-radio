# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 20b-conmutador-axis: componente de Platform Designer (Quartus) para conmutador_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME conmutador_avalon
set_module_property DISPLAY_NAME {Conmutador AXI4-Stream de 4 a 2 (libro, 20b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL conmutador_avalon
add_fileset_file conmutador_avalon.v VERILOG PATH ../rtl/conmutador_avalon.v TOP_LEVEL_FILE
add_fileset_file conmutador_ip.v VERILOG PATH ../rtl/conmutador_ip.v
add_fileset_file conmutador.v VERILOG PATH ../../rtl/conmutador.v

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

add_interface asi_x0 avalon_streaming end
set_interface_property asi_x0 associatedClock clock
set_interface_property asi_x0 associatedReset reset
set_interface_property asi_x0 dataBitsPerSymbol 16
set_interface_property asi_x0 readyLatency 0
add_interface_port asi_x0 asi_x0_data data Input 16
add_interface_port asi_x0 asi_x0_valid valid Input 1
add_interface_port asi_x0 asi_x0_ready ready Output 1
add_interface_port asi_x0 asi_x0_startofpacket startofpacket Input 1
add_interface_port asi_x0 asi_x0_endofpacket endofpacket Input 1
add_interface_port asi_x0 asi_x0_channel channel Input 1

add_interface asi_x1 avalon_streaming end
set_interface_property asi_x1 associatedClock clock
set_interface_property asi_x1 associatedReset reset
set_interface_property asi_x1 dataBitsPerSymbol 16
set_interface_property asi_x1 readyLatency 0
add_interface_port asi_x1 asi_x1_data data Input 16
add_interface_port asi_x1 asi_x1_valid valid Input 1
add_interface_port asi_x1 asi_x1_ready ready Output 1
add_interface_port asi_x1 asi_x1_startofpacket startofpacket Input 1
add_interface_port asi_x1 asi_x1_endofpacket endofpacket Input 1
add_interface_port asi_x1 asi_x1_channel channel Input 1

add_interface asi_x2 avalon_streaming end
set_interface_property asi_x2 associatedClock clock
set_interface_property asi_x2 associatedReset reset
set_interface_property asi_x2 dataBitsPerSymbol 16
set_interface_property asi_x2 readyLatency 0
add_interface_port asi_x2 asi_x2_data data Input 16
add_interface_port asi_x2 asi_x2_valid valid Input 1
add_interface_port asi_x2 asi_x2_ready ready Output 1
add_interface_port asi_x2 asi_x2_startofpacket startofpacket Input 1
add_interface_port asi_x2 asi_x2_endofpacket endofpacket Input 1
add_interface_port asi_x2 asi_x2_channel channel Input 1

add_interface asi_x3 avalon_streaming end
set_interface_property asi_x3 associatedClock clock
set_interface_property asi_x3 associatedReset reset
set_interface_property asi_x3 dataBitsPerSymbol 16
set_interface_property asi_x3 readyLatency 0
add_interface_port asi_x3 asi_x3_data data Input 16
add_interface_port asi_x3 asi_x3_valid valid Input 1
add_interface_port asi_x3 asi_x3_ready ready Output 1
add_interface_port asi_x3 asi_x3_startofpacket startofpacket Input 1
add_interface_port asi_x3 asi_x3_endofpacket endofpacket Input 1
add_interface_port asi_x3 asi_x3_channel channel Input 1

add_interface aso_y0 avalon_streaming start
set_interface_property aso_y0 associatedClock clock
set_interface_property aso_y0 associatedReset reset
set_interface_property aso_y0 dataBitsPerSymbol 16
set_interface_property aso_y0 readyLatency 0
add_interface_port aso_y0 aso_y0_data data Output 16
add_interface_port aso_y0 aso_y0_valid valid Output 1
add_interface_port aso_y0 aso_y0_ready ready Input 1
add_interface_port aso_y0 aso_y0_startofpacket startofpacket Output 1
add_interface_port aso_y0 aso_y0_endofpacket endofpacket Output 1
add_interface_port aso_y0 aso_y0_channel channel Output 2

add_interface aso_y1 avalon_streaming start
set_interface_property aso_y1 associatedClock clock
set_interface_property aso_y1 associatedReset reset
set_interface_property aso_y1 dataBitsPerSymbol 16
set_interface_property aso_y1 readyLatency 0
add_interface_port aso_y1 aso_y1_data data Output 16
add_interface_port aso_y1 aso_y1_valid valid Output 1
add_interface_port aso_y1 aso_y1_ready ready Input 1
add_interface_port aso_y1 aso_y1_startofpacket startofpacket Output 1
add_interface_port aso_y1 aso_y1_endofpacket endofpacket Output 1
add_interface_port aso_y1 aso_y1_channel channel Output 2
