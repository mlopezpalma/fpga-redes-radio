# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 37a-hamming: componente de Platform Designer (Quartus) para secded_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME secded_avalon
set_module_property DISPLAY_NAME {Codificador y decodificador SECDED (72,64) (libro, 37a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL secded_avalon
add_fileset_file secded_avalon.v VERILOG PATH ../rtl/secded_avalon.v TOP_LEVEL_FILE
add_fileset_file secded_ip.v VERILOG PATH ../rtl/secded_ip.v
add_fileset_file secded_fifo.v VERILOG PATH ../rtl/secded_fifo.v
add_fileset_file secded.v VERILOG PATH ../../rtl/secded.v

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

add_interface asi_cod avalon_streaming end
set_interface_property asi_cod associatedClock clock
set_interface_property asi_cod associatedReset reset
set_interface_property asi_cod dataBitsPerSymbol 64
set_interface_property asi_cod readyLatency 0
add_interface_port asi_cod asi_cod_data data Input 64
add_interface_port asi_cod asi_cod_valid valid Input 1
add_interface_port asi_cod asi_cod_ready ready Output 1

add_interface asi_rec avalon_streaming end
set_interface_property asi_rec associatedClock clock
set_interface_property asi_rec associatedReset reset
set_interface_property asi_rec dataBitsPerSymbol 72
set_interface_property asi_rec readyLatency 0
add_interface_port asi_rec asi_rec_data data Input 72
add_interface_port asi_rec asi_rec_valid valid Input 1
add_interface_port asi_rec asi_rec_ready ready Output 1

add_interface aso_pal avalon_streaming start
set_interface_property aso_pal associatedClock clock
set_interface_property aso_pal associatedReset reset
set_interface_property aso_pal dataBitsPerSymbol 72
set_interface_property aso_pal readyLatency 0
add_interface_port aso_pal aso_pal_data data Output 72
add_interface_port aso_pal aso_pal_valid valid Output 1
add_interface_port aso_pal aso_pal_ready ready Input 1

add_interface aso_dec avalon_streaming start
set_interface_property aso_dec associatedClock clock
set_interface_property aso_dec associatedReset reset
set_interface_property aso_dec dataBitsPerSymbol 64
set_interface_property aso_dec readyLatency 0
add_interface_port aso_dec aso_dec_data data Output 64
add_interface_port aso_dec aso_dec_valid valid Output 1
add_interface_port aso_dec aso_dec_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
