# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 35a-udp: componente de Platform Designer (Quartus) para udp_tx_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME udp_tx_avalon
set_module_property DISPLAY_NAME {Emisor UDP por GMII (libro, 35a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL udp_tx_avalon
add_fileset_file udp_tx_avalon.v VERILOG PATH ../rtl/udp_tx_avalon.v TOP_LEVEL_FILE
add_fileset_file udp_tx_ip.v VERILOG PATH ../rtl/udp_tx_ip.v
add_fileset_file udp_tx.v VERILOG PATH ../../rtl/udp_tx.v
add_fileset_file crc.v VERILOG PATH ../../../34c-crc/rtl/crc.v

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

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface txd conduit end
add_interface_port txd coe_txd txd Output 8

add_interface tx_en conduit end
add_interface_port tx_en coe_tx_en tx_en Output 1
