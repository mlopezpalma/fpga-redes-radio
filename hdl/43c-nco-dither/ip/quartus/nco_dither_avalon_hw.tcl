# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 43c-nco-dither: componente de Platform Designer (Quartus) para nco_dither_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME nco_dither_avalon
set_module_property DISPLAY_NAME {NCO de 32 bits con dither de fase (libro, 43c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL nco_dither_avalon
add_fileset_file nco_dither_avalon.v VERILOG PATH ../rtl/nco_dither_avalon.v TOP_LEVEL_FILE
add_fileset_file nco_dither_ip.v VERILOG PATH ../rtl/nco_dither_ip.v
add_fileset_file nco_dither.v VERILOG PATH ../../rtl/nco_dither.v
add_fileset_file tabla_cuarto.hex OTHER PATH ../../rtl/tabla_cuarto.hex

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

add_interface seno conduit end
add_interface_port seno coe_seno seno Output 16

add_interface coseno conduit end
add_interface_port coseno coe_coseno coseno Output 16
