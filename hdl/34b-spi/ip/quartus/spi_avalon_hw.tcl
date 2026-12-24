# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 34b-spi: componente de Platform Designer (Quartus) para spi_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME spi_avalon
set_module_property DISPLAY_NAME {Maestro SPI (libro, 34b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL spi_avalon
add_fileset_file spi_avalon.v VERILOG PATH ../rtl/spi_avalon.v TOP_LEVEL_FILE
add_fileset_file spi_ip.v VERILOG PATH ../rtl/spi_ip.v
add_fileset_file spi_fifo.v VERILOG PATH ../rtl/spi_fifo.v
add_fileset_file spi.v VERILOG PATH ../../rtl/spi.v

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

add_interface asi_tx avalon_streaming end
set_interface_property asi_tx associatedClock clock
set_interface_property asi_tx associatedReset reset
set_interface_property asi_tx dataBitsPerSymbol 8
set_interface_property asi_tx readyLatency 0
add_interface_port asi_tx asi_tx_data data Input 8
add_interface_port asi_tx asi_tx_valid valid Input 1
add_interface_port asi_tx asi_tx_ready ready Output 1
add_interface_port asi_tx asi_tx_startofpacket startofpacket Input 1
add_interface_port asi_tx asi_tx_endofpacket endofpacket Input 1

add_interface aso_rx avalon_streaming start
set_interface_property aso_rx associatedClock clock
set_interface_property aso_rx associatedReset reset
set_interface_property aso_rx dataBitsPerSymbol 8
set_interface_property aso_rx readyLatency 0
add_interface_port aso_rx aso_rx_data data Output 8
add_interface_port aso_rx aso_rx_valid valid Output 1
add_interface_port aso_rx aso_rx_ready ready Input 1

add_interface sck conduit end
add_interface_port sck coe_sck sck Output 1

add_interface mosi conduit end
add_interface_port mosi coe_mosi mosi Output 1

add_interface miso conduit end
add_interface_port miso coe_miso miso Input 1

add_interface cs_n conduit end
add_interface_port cs_n coe_cs_n cs_n Output 1
