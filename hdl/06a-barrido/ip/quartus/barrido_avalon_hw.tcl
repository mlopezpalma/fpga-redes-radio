# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 06a-barrido: componente de Platform Designer (Quartus) para barrido_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME barrido_avalon
set_module_property DISPLAY_NAME {Barrido de LED con pausa (libro, 06a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL barrido_avalon
add_fileset_file barrido_avalon.v VERILOG PATH ../rtl/barrido_avalon.v TOP_LEVEL_FILE
add_fileset_file barrido_ip.v VERILOG PATH ../rtl/barrido_ip.v
add_fileset_file barrido.v VERILOG PATH ../../rtl/barrido.v
add_parameter DIV INTEGER 2700000
set_parameter_property DIV HDL_PARAMETER true
add_parameter M INTEGER 20
set_parameter_property M HDL_PARAMETER true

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

add_interface boton conduit end
add_interface_port boton coe_boton boton Input 1

add_interface led conduit end
add_interface_port led coe_led led Output 6
