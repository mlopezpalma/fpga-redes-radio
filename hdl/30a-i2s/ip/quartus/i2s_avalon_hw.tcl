# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 30a-i2s: componente de Platform Designer (Quartus) para i2s_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME i2s_avalon
set_module_property DISPLAY_NAME {Maestro I2S estéreo (libro, 30a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL i2s_avalon
add_fileset_file i2s_avalon.v VERILOG PATH ../rtl/i2s_avalon.v TOP_LEVEL_FILE
add_fileset_file i2s_ip.v VERILOG PATH ../rtl/i2s_ip.v
add_fileset_file i2s_fifo.v VERILOG PATH ../rtl/i2s_fifo.v
add_fileset_file i2s.v VERILOG PATH ../../rtl/i2s.v
add_parameter DIV INTEGER 4
set_parameter_property DIV HDL_PARAMETER true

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
set_interface_property asi_tx dataBitsPerSymbol 48
set_interface_property asi_tx readyLatency 0
add_interface_port asi_tx asi_tx_data data Input 48
add_interface_port asi_tx asi_tx_valid valid Input 1
add_interface_port asi_tx asi_tx_ready ready Output 1

add_interface aso_rx avalon_streaming start
set_interface_property aso_rx associatedClock clock
set_interface_property aso_rx associatedReset reset
set_interface_property aso_rx dataBitsPerSymbol 48
set_interface_property aso_rx readyLatency 0
add_interface_port aso_rx aso_rx_data data Output 48
add_interface_port aso_rx aso_rx_valid valid Output 1
add_interface_port aso_rx aso_rx_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface bclk conduit end
add_interface_port bclk coe_bclk bclk Output 1

add_interface lrck conduit end
add_interface_port lrck coe_lrck lrck Output 1

add_interface sd_out conduit end
add_interface_port sd_out coe_sd_out sd_out Output 1

add_interface sd_in conduit end
add_interface_port sd_in coe_sd_in sd_in Input 1
