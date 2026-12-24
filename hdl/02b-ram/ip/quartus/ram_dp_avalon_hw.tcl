# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 02b-ram: componente de Platform Designer (Quartus) para ram_dp_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME ram_dp_avalon
set_module_property DISPLAY_NAME {RAM de doble puerto de 1024 × 16 bits (libro, 02b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL ram_dp_avalon
add_fileset_file ram_dp_avalon.v VERILOG PATH ../rtl/ram_dp_avalon.v TOP_LEVEL_FILE
add_fileset_file ram_dp_ip.v VERILOG PATH ../rtl/ram_dp_ip.v
add_fileset_file ram_dp_fifo.v VERILOG PATH ../rtl/ram_dp_fifo.v
add_fileset_file ram.v VERILOG PATH ../../rtl/ram.v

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

add_interface asi_esc avalon_streaming end
set_interface_property asi_esc associatedClock clock
set_interface_property asi_esc associatedReset reset
set_interface_property asi_esc dataBitsPerSymbol 32
set_interface_property asi_esc readyLatency 0
add_interface_port asi_esc asi_esc_data data Input 32
add_interface_port asi_esc asi_esc_valid valid Input 1
add_interface_port asi_esc asi_esc_ready ready Output 1

add_interface asi_dir avalon_streaming end
set_interface_property asi_dir associatedClock clock
set_interface_property asi_dir associatedReset reset
set_interface_property asi_dir dataBitsPerSymbol 16
set_interface_property asi_dir readyLatency 0
add_interface_port asi_dir asi_dir_data data Input 16
add_interface_port asi_dir asi_dir_valid valid Input 1
add_interface_port asi_dir asi_dir_ready ready Output 1

add_interface aso_dato avalon_streaming start
set_interface_property aso_dato associatedClock clock
set_interface_property aso_dato associatedReset reset
set_interface_property aso_dato dataBitsPerSymbol 16
set_interface_property aso_dato readyLatency 0
add_interface_port aso_dato aso_dato_data data Output 16
add_interface_port aso_dato aso_dato_valid valid Output 1
add_interface_port aso_dato aso_dato_ready ready Input 1
