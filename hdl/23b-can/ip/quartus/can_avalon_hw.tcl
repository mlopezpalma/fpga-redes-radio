# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 23b-can: componente de Platform Designer (Quartus) para can_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME can_avalon
set_module_property DISPLAY_NAME {Nodo CAN 2.0A (libro, 23b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL can_avalon
add_fileset_file can_avalon.v VERILOG PATH ../rtl/can_avalon.v TOP_LEVEL_FILE
add_fileset_file can_ip.v VERILOG PATH ../rtl/can_ip.v
add_fileset_file can_nodo.v VERILOG PATH ../../rtl/can_nodo.v
add_parameter BRP INTEGER 2
set_parameter_property BRP HDL_PARAMETER true
add_parameter TSEG1 INTEGER 6
set_parameter_property TSEG1 HDL_PARAMETER true
add_parameter TSEG2 INTEGER 3
set_parameter_property TSEG2 HDL_PARAMETER true
add_parameter SJW INTEGER 2
set_parameter_property SJW HDL_PARAMETER true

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
add_interface_port avs avs_address address Input 4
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

add_interface can_tx conduit end
add_interface_port can_tx coe_can_tx can_tx Output 1

add_interface can_rx conduit end
add_interface_port can_rx coe_can_rx can_rx Input 1
