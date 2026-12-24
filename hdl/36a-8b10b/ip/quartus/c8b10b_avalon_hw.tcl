# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 36a-8b10b: componente de Platform Designer (Quartus) para c8b10b_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME c8b10b_avalon
set_module_property DISPLAY_NAME {Codificador y decodificador 8b/10b (libro, 36a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL c8b10b_avalon
add_fileset_file c8b10b_avalon.v VERILOG PATH ../rtl/c8b10b_avalon.v TOP_LEVEL_FILE
add_fileset_file c8b10b_ip.v VERILOG PATH ../rtl/c8b10b_ip.v
add_fileset_file c8b10b_fifo.v VERILOG PATH ../rtl/c8b10b_fifo.v
add_fileset_file c8b10b.v VERILOG PATH ../../rtl/c8b10b.v
add_fileset_file dec_tabla.hex OTHER PATH ../../rtl/dec_tabla.hex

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

add_interface asi_cod_ent avalon_streaming end
set_interface_property asi_cod_ent associatedClock clock
set_interface_property asi_cod_ent associatedReset reset
set_interface_property asi_cod_ent dataBitsPerSymbol 8
set_interface_property asi_cod_ent readyLatency 0
add_interface_port asi_cod_ent asi_cod_ent_data data Input 8
add_interface_port asi_cod_ent asi_cod_ent_valid valid Input 1
add_interface_port asi_cod_ent asi_cod_ent_ready ready Output 1
add_interface_port asi_cod_ent asi_cod_ent_channel channel Input 1

add_interface asi_dec_ent avalon_streaming end
set_interface_property asi_dec_ent associatedClock clock
set_interface_property asi_dec_ent associatedReset reset
set_interface_property asi_dec_ent dataBitsPerSymbol 16
set_interface_property asi_dec_ent readyLatency 0
add_interface_port asi_dec_ent asi_dec_ent_data data Input 16
add_interface_port asi_dec_ent asi_dec_ent_valid valid Input 1
add_interface_port asi_dec_ent asi_dec_ent_ready ready Output 1

add_interface aso_cod avalon_streaming start
set_interface_property aso_cod associatedClock clock
set_interface_property aso_cod associatedReset reset
set_interface_property aso_cod dataBitsPerSymbol 16
set_interface_property aso_cod readyLatency 0
add_interface_port aso_cod aso_cod_data data Output 16
add_interface_port aso_cod aso_cod_valid valid Output 1
add_interface_port aso_cod aso_cod_ready ready Input 1
add_interface_port aso_cod aso_cod_channel channel Output 1

add_interface aso_dec avalon_streaming start
set_interface_property aso_dec associatedClock clock
set_interface_property aso_dec associatedReset reset
set_interface_property aso_dec dataBitsPerSymbol 16
set_interface_property aso_dec readyLatency 0
add_interface_port aso_dec aso_dec_data data Output 16
add_interface_port aso_dec aso_dec_valid valid Output 1
add_interface_port aso_dec aso_dec_ready ready Input 1
add_interface_port aso_dec aso_dec_channel channel Output 2

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
