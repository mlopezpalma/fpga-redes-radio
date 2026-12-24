# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 19b-soc-picorv32: componente de Platform Designer (Quartus) para soc_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME soc_avalon
set_module_property DISPLAY_NAME {SoC PicoRV32 con acelerador (libro, 19b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL soc_avalon
add_fileset_file soc_avalon.v VERILOG PATH ../rtl/soc_avalon.v TOP_LEVEL_FILE
add_fileset_file soc_ip.v VERILOG PATH ../rtl/soc_ip.v
add_fileset_file soc_fifo.v VERILOG PATH ../rtl/soc_fifo.v
add_fileset_file soc.v VERILOG PATH ../../rtl/soc.v
add_fileset_file acelerador_wb.v VERILOG PATH ../../../19a-acelerador-wb/rtl/acelerador_wb.v
add_fileset_file picorv32.v VERILOG PATH ../../../../terceros/picorv32/picorv32.v
add_fileset_file firmware.hex OTHER PATH ../../rtl/firmware.hex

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

add_interface aso_salida avalon_streaming start
set_interface_property aso_salida associatedClock clock
set_interface_property aso_salida associatedReset reset
set_interface_property aso_salida dataBitsPerSymbol 32
set_interface_property aso_salida readyLatency 0
add_interface_port aso_salida aso_salida_data data Output 32
add_interface_port aso_salida aso_salida_valid valid Output 1
add_interface_port aso_salida aso_salida_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
