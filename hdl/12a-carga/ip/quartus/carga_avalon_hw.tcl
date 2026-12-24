# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 12a-carga: componente de Platform Designer (Quartus) para carga_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME carga_avalon
set_module_property DISPLAY_NAME {Carga de prueba con firma (libro, 12a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL carga_avalon
add_fileset_file carga_avalon.v VERILOG PATH ../rtl/carga_avalon.v TOP_LEVEL_FILE
add_fileset_file carga_ip.v VERILOG PATH ../rtl/carga_ip.v
add_fileset_file carga.v VERILOG PATH ../../rtl/carga.v
add_parameter K INTEGER 16
set_parameter_property K HDL_PARAMETER true
add_parameter CICLOS INTEGER 65536
set_parameter_property CICLOS HDL_PARAMETER true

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

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface fin conduit end
add_interface_port fin coe_fin fin Output 1

add_interface firma conduit end
add_interface_port firma coe_firma firma Output 16
