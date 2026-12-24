# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 31c-clasificador: componente de Platform Designer (Quartus) para clasificador_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME clasificador_avalon
set_module_property DISPLAY_NAME {Clasificador de sonidos (libro, 31c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL clasificador_avalon
add_fileset_file clasificador_avalon.v VERILOG PATH ../rtl/clasificador_avalon.v TOP_LEVEL_FILE
add_fileset_file clasificador_ip.v VERILOG PATH ../rtl/clasificador_ip.v
add_fileset_file clasificador_fifo.v VERILOG PATH ../rtl/clasificador_fifo.v
add_fileset_file clasificador.v VERILOG PATH ../../rtl/clasificador.v
add_fileset_file pesos1.hex OTHER PATH ../../rtl/pesos1.hex
add_fileset_file pesos2.hex OTHER PATH ../../rtl/pesos2.hex
add_fileset_file sesgos1.hex OTHER PATH ../../rtl/sesgos1.hex
add_fileset_file sesgos2.hex OTHER PATH ../../rtl/sesgos2.hex
add_fileset_file red.vh OTHER PATH ../../rtl/red.vh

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
set_interface_property asi_x dataBitsPerSymbol 16
set_interface_property asi_x readyLatency 0
add_interface_port asi_x asi_x_data data Input 16
add_interface_port asi_x asi_x_valid valid Input 1
add_interface_port asi_x asi_x_ready ready Output 1

add_interface aso_clase avalon_streaming start
set_interface_property aso_clase associatedClock clock
set_interface_property aso_clase associatedReset reset
set_interface_property aso_clase dataBitsPerSymbol 8
set_interface_property aso_clase readyLatency 0
add_interface_port aso_clase aso_clase_data data Output 8
add_interface_port aso_clase aso_clase_valid valid Output 1
add_interface_port aso_clase aso_clase_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
