# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 39a-clarke-park: componente de Platform Designer (Quartus) para clarke_park_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME clarke_park_avalon
set_module_property DISPLAY_NAME {Transformadas de Clarke y Park con CORDIC (libro, 39a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL clarke_park_avalon
add_fileset_file clarke_park_avalon.v VERILOG PATH ../rtl/clarke_park_avalon.v TOP_LEVEL_FILE
add_fileset_file clarke_park_ip.v VERILOG PATH ../rtl/clarke_park_ip.v
add_fileset_file clarke_park_fifo.v VERILOG PATH ../rtl/clarke_park_fifo.v
add_fileset_file cordic.v VERILOG PATH ../../../43b-cordic/rtl/cordic.v
add_fileset_file clarke_park.v VERILOG PATH ../../rtl/clarke_park.v
add_fileset_file cordic_atan.vh OTHER PATH ../../rtl/cordic_atan.vh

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

add_interface asi_iab avalon_streaming end
set_interface_property asi_iab associatedClock clock
set_interface_property asi_iab associatedReset reset
set_interface_property asi_iab dataBitsPerSymbol 48
set_interface_property asi_iab readyLatency 0
add_interface_port asi_iab asi_iab_data data Input 48
add_interface_port asi_iab asi_iab_valid valid Input 1
add_interface_port asi_iab asi_iab_ready ready Output 1

add_interface aso_idq avalon_streaming start
set_interface_property aso_idq associatedClock clock
set_interface_property aso_idq associatedReset reset
set_interface_property aso_idq dataBitsPerSymbol 40
set_interface_property aso_idq readyLatency 0
add_interface_port aso_idq aso_idq_data data Output 40
add_interface_port aso_idq aso_idq_valid valid Output 1
add_interface_port aso_idq aso_idq_ready ready Input 1
