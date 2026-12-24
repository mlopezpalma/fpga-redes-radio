# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 37b-viterbi: componente de Platform Designer (Quartus) para viterbi_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME viterbi_avalon
set_module_property DISPLAY_NAME {Decodificador de Viterbi K = 7 (libro, 37b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL viterbi_avalon
add_fileset_file viterbi_avalon.v VERILOG PATH ../rtl/viterbi_avalon.v TOP_LEVEL_FILE
add_fileset_file viterbi_ip.v VERILOG PATH ../rtl/viterbi_ip.v
add_fileset_file viterbi_fifo.v VERILOG PATH ../rtl/viterbi_fifo.v
add_fileset_file viterbi.v VERILOG PATH ../../rtl/viterbi.v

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

add_interface asi_sim avalon_streaming end
set_interface_property asi_sim associatedClock clock
set_interface_property asi_sim associatedReset reset
set_interface_property asi_sim dataBitsPerSymbol 8
set_interface_property asi_sim readyLatency 0
add_interface_port asi_sim asi_sim_data data Input 8
add_interface_port asi_sim asi_sim_valid valid Input 1
add_interface_port asi_sim asi_sim_ready ready Output 1

add_interface aso_bits avalon_streaming start
set_interface_property aso_bits associatedClock clock
set_interface_property aso_bits associatedReset reset
set_interface_property aso_bits dataBitsPerSymbol 16
set_interface_property aso_bits readyLatency 0
add_interface_port aso_bits aso_bits_data data Output 16
add_interface_port aso_bits aso_bits_valid valid Output 1
add_interface_port aso_bits aso_bits_ready ready Input 1
