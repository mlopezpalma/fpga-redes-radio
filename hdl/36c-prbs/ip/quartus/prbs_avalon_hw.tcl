# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 36c-prbs: componente de Platform Designer (Quartus) para prbs_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME prbs_avalon
set_module_property DISPLAY_NAME {Generador y comprobador PRBS7 (libro, 36c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL prbs_avalon
add_fileset_file prbs_avalon.v VERILOG PATH ../rtl/prbs_avalon.v TOP_LEVEL_FILE
add_fileset_file prbs_ip.v VERILOG PATH ../rtl/prbs_ip.v
add_fileset_file prbs.v VERILOG PATH ../../rtl/prbs.v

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

add_interface asi_chk avalon_streaming end
set_interface_property asi_chk associatedClock clock
set_interface_property asi_chk associatedReset reset
set_interface_property asi_chk dataBitsPerSymbol 16
set_interface_property asi_chk readyLatency 0
add_interface_port asi_chk asi_chk_data data Input 16
add_interface_port asi_chk asi_chk_valid valid Input 1
add_interface_port asi_chk asi_chk_ready ready Output 1

add_interface gen conduit end
add_interface_port gen coe_gen gen Output 10

add_interface err_pal conduit end
add_interface_port err_pal coe_err_pal err_pal Output 10
