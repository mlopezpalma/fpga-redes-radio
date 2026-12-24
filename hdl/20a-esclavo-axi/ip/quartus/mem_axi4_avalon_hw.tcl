# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 20a-esclavo-axi: componente de Platform Designer (Quartus) para mem_axi4_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME mem_axi4_avalon
set_module_property DISPLAY_NAME {Memoria AXI4 de 256 palabras (libro, 20a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL mem_axi4_avalon
add_fileset_file mem_axi4_avalon.v VERILOG PATH ../rtl/mem_axi4_avalon.v TOP_LEVEL_FILE
add_fileset_file mem_axi4_ip.v VERILOG PATH ../rtl/mem_axi4_ip.v
add_fileset_file mem_axi4_puente.v VERILOG PATH ../rtl/mem_axi4_puente.v
add_fileset_file axi_mem.v VERILOG PATH ../../rtl/axi_mem.v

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
set_interface_property avs readLatency 0
set_interface_property avs readWaitTime 0
set_interface_property avs writeWaitTime 0
set_interface_property avs maximumPendingReadTransactions 0
add_interface_port avs avs_address address Input 8
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32
add_interface_port avs avs_waitrequest waitrequest Output 1
