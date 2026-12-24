# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 59b-palabras: componente de Platform Designer (Quartus) para palabras_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME palabras_avalon
set_module_property DISPLAY_NAME {Palabras clave con la red densa de 53a (libro, 59b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL palabras_avalon
add_fileset_file palabras_avalon.v VERILOG PATH ../rtl/palabras_avalon.v TOP_LEVEL_FILE
add_fileset_file palabras_ip.v VERILOG PATH ../rtl/palabras_ip.v
add_fileset_file palabras_fifo.v VERILOG PATH ../rtl/palabras_fifo.v
add_fileset_file mlp.v VERILOG PATH ../../../53a-mlp-mnist/rtl/mlp.v
add_fileset_file w1.hex OTHER PATH ../../rtl/w1.hex
add_fileset_file w2.hex OTHER PATH ../../rtl/w2.hex
add_fileset_file b1.hex OTHER PATH ../../rtl/b1.hex
add_fileset_file b2.hex OTHER PATH ../../rtl/b2.hex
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

add_interface asi_esp avalon_streaming end
set_interface_property asi_esp associatedClock clock
set_interface_property asi_esp associatedReset reset
set_interface_property asi_esp dataBitsPerSymbol 64
set_interface_property asi_esp readyLatency 0
add_interface_port asi_esp asi_esp_data data Input 64
add_interface_port asi_esp asi_esp_valid valid Input 1
add_interface_port asi_esp asi_esp_ready ready Output 1

add_interface aso_c avalon_streaming start
set_interface_property aso_c associatedClock clock
set_interface_property aso_c associatedReset reset
set_interface_property aso_c dataBitsPerSymbol 40
set_interface_property aso_c readyLatency 0
add_interface_port aso_c aso_c_data data Output 40
add_interface_port aso_c aso_c_valid valid Output 1
add_interface_port aso_c aso_c_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
