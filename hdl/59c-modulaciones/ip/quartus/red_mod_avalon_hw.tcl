# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 59c-modulaciones: componente de Platform Designer (Quartus) para red_mod_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME red_mod_avalon
set_module_property DISPLAY_NAME {Red de modulaciones 28-32-16-7 (libro, 59c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL red_mod_avalon
add_fileset_file red_mod_avalon.v VERILOG PATH ../rtl/red_mod_avalon.v TOP_LEVEL_FILE
add_fileset_file red_mod_ip.v VERILOG PATH ../rtl/red_mod_ip.v
add_fileset_file red_mod_fifo.v VERILOG PATH ../rtl/red_mod_fifo.v
add_fileset_file neurona.v VERILOG PATH ../../../51a-neurona/rtl/neurona.v
add_fileset_file red_mod.v VERILOG PATH ../../rtl/red_mod.v
add_fileset_file pesos.hex OTHER PATH ../../rtl/pesos.hex
add_fileset_file sesgos.hex OTHER PATH ../../rtl/sesgos.hex
add_fileset_file requant.vh OTHER PATH ../../rtl/requant.vh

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

add_interface asi_rasgos avalon_streaming end
set_interface_property asi_rasgos associatedClock clock
set_interface_property asi_rasgos associatedReset reset
set_interface_property asi_rasgos dataBitsPerSymbol 8
set_interface_property asi_rasgos readyLatency 0
add_interface_port asi_rasgos asi_rasgos_data data Input 8
add_interface_port asi_rasgos asi_rasgos_valid valid Input 1
add_interface_port asi_rasgos asi_rasgos_ready ready Output 1

add_interface aso_c avalon_streaming start
set_interface_property aso_c associatedClock clock
set_interface_property aso_c associatedReset reset
set_interface_property aso_c dataBitsPerSymbol 16
set_interface_property aso_c readyLatency 0
add_interface_port aso_c aso_c_data data Output 16
add_interface_port aso_c aso_c_valid valid Output 1
add_interface_port aso_c aso_c_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
