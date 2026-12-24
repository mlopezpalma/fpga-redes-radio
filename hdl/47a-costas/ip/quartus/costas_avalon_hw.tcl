# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 47a-costas: componente de Platform Designer (Quartus) para costas_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME costas_avalon
set_module_property DISPLAY_NAME {Lazo de Costas BPSK y QPSK (libro, 47a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL costas_avalon
add_fileset_file costas_avalon.v VERILOG PATH ../rtl/costas_avalon.v TOP_LEVEL_FILE
add_fileset_file costas_ip.v VERILOG PATH ../rtl/costas_ip.v
add_fileset_file nco.v VERILOG PATH ../../../43a-nco/rtl/nco.v
add_fileset_file costas.v VERILOG PATH ../../rtl/costas.v
add_fileset_file tabla_cuarto.hex OTHER PATH ../../rtl/tabla_cuarto.hex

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

add_interface ent_i conduit end
add_interface_port ent_i coe_ent_i ent_i Input 12

add_interface ent_q conduit end
add_interface_port ent_q coe_ent_q ent_q Input 12

add_interface sal_i conduit end
add_interface_port sal_i coe_sal_i sal_i Output 13

add_interface sal_q conduit end
add_interface_port sal_q coe_sal_q sal_q Output 13

add_interface err conduit end
add_interface_port err coe_err err Output 14
