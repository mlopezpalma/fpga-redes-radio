# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 45b-fm: componente de Platform Designer (Quartus) para fm_discriminador_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME fm_discriminador_avalon
set_module_property DISPLAY_NAME {Discriminador de FM por arcotangente (libro, 45b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL fm_discriminador_avalon
add_fileset_file fm_discriminador_avalon.v VERILOG PATH ../rtl/fm_discriminador_avalon.v TOP_LEVEL_FILE
add_fileset_file fm_discriminador_ip.v VERILOG PATH ../rtl/fm_discriminador_ip.v
add_fileset_file fm_discriminador_fifo.v VERILOG PATH ../rtl/fm_discriminador_fifo.v
add_fileset_file cordic_vector.v VERILOG PATH ../../../../soluciones/43-e10-cordic-vector/rtl/cordic_vector.v
add_fileset_file fm_discriminador.v VERILOG PATH ../../rtl/fm_discriminador.v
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

add_interface asi_iq avalon_streaming end
set_interface_property asi_iq associatedClock clock
set_interface_property asi_iq associatedReset reset
set_interface_property asi_iq dataBitsPerSymbol 32
set_interface_property asi_iq readyLatency 0
add_interface_port asi_iq asi_iq_data data Input 32
add_interface_port asi_iq asi_iq_valid valid Input 1
add_interface_port asi_iq asi_iq_ready ready Output 1

add_interface aso_a avalon_streaming start
set_interface_property aso_a associatedClock clock
set_interface_property aso_a associatedReset reset
set_interface_property aso_a dataBitsPerSymbol 32
set_interface_property aso_a readyLatency 0
add_interface_port aso_a aso_a_data data Output 32
add_interface_port aso_a aso_a_valid valid Output 1
add_interface_port aso_a aso_a_ready ready Input 1
add_interface_port aso_a aso_a_channel channel Output 18
