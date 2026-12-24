# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 01a-contador-led: componente de Platform Designer (Quartus) para led_respira_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME led_respira_avalon
set_module_property DISPLAY_NAME {LED que parpadea y LED que respira (libro, 01a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL led_respira_avalon
add_fileset_file led_respira_avalon.v VERILOG PATH ../rtl/led_respira_avalon.v TOP_LEVEL_FILE
add_fileset_file led_respira_ip.v VERILOG PATH ../rtl/led_respira_ip.v
add_fileset_file led_respira.v VERILOG PATH ../../rtl/led_respira.v
add_parameter N INTEGER 25
set_parameter_property N HDL_PARAMETER true
add_parameter W INTEGER 8
set_parameter_property W HDL_PARAMETER true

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

add_interface led_parpadeo conduit end
add_interface_port led_parpadeo coe_led_parpadeo led_parpadeo Output 1

add_interface led_respira conduit end
add_interface_port led_respira coe_led_respira led_respira Output 1
