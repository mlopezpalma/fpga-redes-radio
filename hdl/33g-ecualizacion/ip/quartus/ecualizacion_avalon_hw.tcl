# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 33g-ecualizacion: componente de Platform Designer (Quartus) para ecualizacion_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME ecualizacion_avalon
set_module_property DISPLAY_NAME {Ecualización de histograma y tabla gamma (libro, 33g)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL ecualizacion_avalon
add_fileset_file ecualizacion_avalon.v VERILOG PATH ../rtl/ecualizacion_avalon.v TOP_LEVEL_FILE
add_fileset_file ecualizacion_ip.v VERILOG PATH ../rtl/ecualizacion_ip.v
add_fileset_file ecualizacion_fifo.v VERILOG PATH ../rtl/ecualizacion_fifo.v
add_fileset_file ecualizacion.v VERILOG PATH ../../rtl/ecualizacion.v
add_parameter ANCHO INTEGER 640
set_parameter_property ANCHO HDL_PARAMETER true
add_parameter ALTO INTEGER 480
set_parameter_property ALTO HDL_PARAMETER true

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

add_interface asi_x avalon_streaming end
set_interface_property asi_x associatedClock clock
set_interface_property asi_x associatedReset reset
set_interface_property asi_x dataBitsPerSymbol 8
set_interface_property asi_x readyLatency 0
add_interface_port asi_x asi_x_data data Input 8
add_interface_port asi_x asi_x_valid valid Input 1
add_interface_port asi_x asi_x_ready ready Output 1
add_interface_port asi_x asi_x_channel channel Input 1

add_interface aso_y avalon_streaming start
set_interface_property aso_y associatedClock clock
set_interface_property aso_y associatedReset reset
set_interface_property aso_y dataBitsPerSymbol 8
set_interface_property aso_y readyLatency 0
add_interface_port aso_y aso_y_data data Output 8
add_interface_port aso_y aso_y_valid valid Output 1
add_interface_port aso_y aso_y_ready ready Input 1
add_interface_port aso_y aso_y_channel channel Output 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
