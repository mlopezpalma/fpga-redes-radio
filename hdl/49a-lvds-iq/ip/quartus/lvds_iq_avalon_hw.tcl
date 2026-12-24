# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 49a-lvds-iq: componente de Platform Designer (Quartus) para lvds_iq_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME lvds_iq_avalon
set_module_property DISPLAY_NAME {Desentramado LVDS del AD9361 (libro, 49a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL lvds_iq_avalon
add_fileset_file lvds_iq_avalon.v VERILOG PATH ../rtl/lvds_iq_avalon.v TOP_LEVEL_FILE
add_fileset_file lvds_iq_ip.v VERILOG PATH ../rtl/lvds_iq_ip.v
add_fileset_file lvds_iq_fifo.v VERILOG PATH ../rtl/lvds_iq_fifo.v
add_fileset_file lvds_iq.v VERILOG PATH ../../rtl/lvds_iq.v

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

add_interface aso_iq avalon_streaming start
set_interface_property aso_iq associatedClock clock
set_interface_property aso_iq associatedReset reset
set_interface_property aso_iq dataBitsPerSymbol 48
set_interface_property aso_iq readyLatency 0
add_interface_port aso_iq aso_iq_data data Output 48
add_interface_port aso_iq aso_iq_valid valid Output 1
add_interface_port aso_iq aso_iq_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface d_r conduit end
add_interface_port d_r coe_d_r d_r Input 6

add_interface d_f conduit end
add_interface_port d_f coe_d_f d_f Input 6

add_interface fr_r conduit end
add_interface_port fr_r coe_fr_r fr_r Input 1

add_interface fr_f conduit end
add_interface_port fr_f coe_fr_f fr_f Input 1
