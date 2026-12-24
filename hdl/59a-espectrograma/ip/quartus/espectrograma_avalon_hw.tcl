# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 59a-espectrograma: componente de Platform Designer (Quartus) para espectrograma_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME espectrograma_avalon
set_module_property DISPLAY_NAME {Espectrograma mel logarítmico (libro, 59a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL espectrograma_avalon
add_fileset_file espectrograma_avalon.v VERILOG PATH ../rtl/espectrograma_avalon.v TOP_LEVEL_FILE
add_fileset_file espectrograma_ip.v VERILOG PATH ../rtl/espectrograma_ip.v
add_fileset_file espectrograma_fifo.v VERILOG PATH ../rtl/espectrograma_fifo.v
add_fileset_file fft.v VERILOG PATH ../../../28a-fft/rtl/fft.v
add_fileset_file espectrograma.v VERILOG PATH ../../rtl/espectrograma.v
add_fileset_file hann.hex OTHER PATH ../../rtl/hann.hex
add_fileset_file bandas.hex OTHER PATH ../../rtl/bandas.hex
add_fileset_file w8.hex OTHER PATH ../../rtl/w8.hex
add_fileset_file w16.hex OTHER PATH ../../rtl/w16.hex
add_fileset_file w32.hex OTHER PATH ../../rtl/w32.hex
add_fileset_file w64.hex OTHER PATH ../../rtl/w64.hex
add_fileset_file w128.hex OTHER PATH ../../rtl/w128.hex
add_fileset_file w256.hex OTHER PATH ../../rtl/w256.hex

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

add_interface asi_x avalon_streaming end
set_interface_property asi_x associatedClock clock
set_interface_property asi_x associatedReset reset
set_interface_property asi_x dataBitsPerSymbol 16
set_interface_property asi_x readyLatency 0
add_interface_port asi_x asi_x_data data Input 16
add_interface_port asi_x asi_x_valid valid Input 1
add_interface_port asi_x asi_x_ready ready Output 1

add_interface aso_l avalon_streaming start
set_interface_property aso_l associatedClock clock
set_interface_property aso_l associatedReset reset
set_interface_property aso_l dataBitsPerSymbol 8
set_interface_property aso_l readyLatency 0
add_interface_port aso_l aso_l_data data Output 8
add_interface_port aso_l aso_l_valid valid Output 1
add_interface_port aso_l aso_l_ready ready Input 1
add_interface_port aso_l aso_l_channel channel Output 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
