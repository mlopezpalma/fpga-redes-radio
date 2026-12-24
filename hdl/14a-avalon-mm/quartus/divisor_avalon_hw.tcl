# 14a-avalon-mm: componente de Platform Designer para divisor_avalon.
# No se ha ejecutado aquí (Quartus no está instalado): comprobar en la placa.
package require -exact qsys 16.1

set_module_property NAME divisor_avalon
set_module_property DISPLAY_NAME "Divisor Avalon-MM (libro, 14a)"
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL divisor_avalon
add_fileset_file divisor_avalon.v VERILOG \
    PATH ../rtl/divisor_avalon.v TOP_LEVEL_FILE

add_parameter W INTEGER 32
set_parameter_property W HDL_PARAMETER true
set_parameter_property W ALLOWED_RANGES 2:32

# reloj y reset síncrono (se activa y se suelta con el flanco)
add_interface clock clock end
add_interface_port clock clk clk Input 1
add_interface reset reset end
set_interface_property reset associatedClock clock
set_interface_property reset synchronousEdges BOTH
add_interface_port reset rst reset Input 1

# agente Avalon-MM: direcciones de palabra y lectura con latencia fija de 1
add_interface s0 avalon end
set_interface_property s0 associatedClock clock
set_interface_property s0 associatedReset reset
set_interface_property s0 addressUnits WORDS
set_interface_property s0 readLatency 1
add_interface_port s0 avs_address     address     Input  3
add_interface_port s0 avs_read        read        Input  1
add_interface_port s0 avs_write       write       Input  1
add_interface_port s0 avs_writedata   writedata   Input  32
add_interface_port s0 avs_byteenable  byteenable  Input  4
add_interface_port s0 avs_waitrequest waitrequest Output 1
add_interface_port s0 avs_readdata    readdata    Output 32
