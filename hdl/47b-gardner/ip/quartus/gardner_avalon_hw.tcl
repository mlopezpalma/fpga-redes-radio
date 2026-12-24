# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 47b-gardner: componente de Platform Designer (Quartus) para gardner_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME gardner_avalon
set_module_property DISPLAY_NAME {Recuperación de reloj de Gardner (libro, 47b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL gardner_avalon
add_fileset_file gardner_avalon.v VERILOG PATH ../rtl/gardner_avalon.v TOP_LEVEL_FILE
add_fileset_file gardner_ip.v VERILOG PATH ../rtl/gardner_ip.v
add_fileset_file gardner_fifo.v VERILOG PATH ../rtl/gardner_fifo.v
add_fileset_file gardner.v VERILOG PATH ../../rtl/gardner.v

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

add_interface aso_s avalon_streaming start
set_interface_property aso_s associatedClock clock
set_interface_property aso_s associatedReset reset
set_interface_property aso_s dataBitsPerSymbol 16
set_interface_property aso_s readyLatency 0
add_interface_port aso_s aso_s_data data Output 16
add_interface_port aso_s aso_s_valid valid Output 1
add_interface_port aso_s aso_s_ready ready Input 1

add_interface ent conduit end
add_interface_port ent coe_ent ent Input 12
