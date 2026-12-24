# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 08b-producto-q: componente de Platform Designer (Quartus) para producto_q_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME producto_q_avalon
set_module_property DISPLAY_NAME {Producto Q1.15 con redondeo a par y saturación (libro, 08b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL producto_q_avalon
add_fileset_file producto_q_avalon.v VERILOG PATH ../rtl/producto_q_avalon.v TOP_LEVEL_FILE
add_fileset_file producto_q_ip.v VERILOG PATH ../rtl/producto_q_ip.v
add_fileset_file producto_q.v VERILOG PATH ../../rtl/producto_q.v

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
add_interface_port avs avs_address address Input 3
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32

add_interface y conduit end
add_interface_port y coe_y y Output 16
