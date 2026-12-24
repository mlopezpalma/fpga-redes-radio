# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 35b-rgmii-tx: componente de Platform Designer (Quartus) para udp_rgmii_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME udp_rgmii_avalon
set_module_property DISPLAY_NAME {Emisor UDP por RGMII (libro, 35b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL udp_rgmii_avalon
add_fileset_file udp_rgmii_avalon.v VERILOG PATH ../rtl/udp_rgmii_avalon.v TOP_LEVEL_FILE
add_fileset_file udp_rgmii_ip.v VERILOG PATH ../rtl/udp_rgmii_ip.v
add_fileset_file udp_rgmii.v VERILOG PATH ../../rtl/udp_rgmii.v
add_fileset_file rgmii_tx.v VERILOG PATH ../../rtl/rgmii_tx.v
add_fileset_file udp_tx.v VERILOG PATH ../../../35a-udp/rtl/udp_tx.v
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

add_interface d_sub conduit end
add_interface_port d_sub coe_d_sub d_sub Output 4

add_interface d_baj conduit end
add_interface_port d_baj coe_d_baj d_baj Output 4

add_interface ctl_sub conduit end
add_interface_port ctl_sub coe_ctl_sub ctl_sub Output 1

add_interface ctl_baj conduit end
add_interface_port ctl_baj coe_ctl_baj ctl_baj Output 1
