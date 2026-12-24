# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 48a-ofdm: componente de Platform Designer (Quartus) para ofdm_tx_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME ofdm_tx_avalon
set_module_property DISPLAY_NAME {Modulador OFDM de 64 subportadoras (libro, 48a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL ofdm_tx_avalon
add_fileset_file ofdm_tx_avalon.v VERILOG PATH ../rtl/ofdm_tx_avalon.v TOP_LEVEL_FILE
add_fileset_file ofdm_tx_ip.v VERILOG PATH ../rtl/ofdm_tx_ip.v
add_fileset_file ofdm_tx_fifo.v VERILOG PATH ../rtl/ofdm_tx_fifo.v
add_fileset_file fft.v VERILOG PATH ../../../28a-fft/rtl/fft.v
add_fileset_file ifft64.v VERILOG PATH ../../../28a-fft/rtl/ifft64.v
add_fileset_file ofdm_tx.v VERILOG PATH ../../rtl/ofdm_tx.v
add_fileset_file w8.hex OTHER PATH ../../rtl/w8.hex
add_fileset_file w16.hex OTHER PATH ../../rtl/w16.hex
add_fileset_file w32.hex OTHER PATH ../../rtl/w32.hex
add_fileset_file w64.hex OTHER PATH ../../rtl/w64.hex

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

add_interface asi_d avalon_streaming end
set_interface_property asi_d associatedClock clock
set_interface_property asi_d associatedReset reset
set_interface_property asi_d dataBitsPerSymbol 8
set_interface_property asi_d readyLatency 0
add_interface_port asi_d asi_d_data data Input 8
add_interface_port asi_d asi_d_valid valid Input 1
add_interface_port asi_d asi_d_ready ready Output 1

add_interface aso_x avalon_streaming start
set_interface_property aso_x associatedClock clock
set_interface_property aso_x associatedReset reset
set_interface_property aso_x dataBitsPerSymbol 32
set_interface_property aso_x readyLatency 0
add_interface_port aso_x aso_x_data data Output 32
add_interface_port aso_x aso_x_valid valid Output 1
add_interface_port aso_x aso_x_ready ready Input 1
add_interface_port aso_x aso_x_channel channel Output 1
