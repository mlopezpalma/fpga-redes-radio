# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 38a-cuadratura: componente de Platform Designer (Quartus) para cuadratura_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME cuadratura_avalon
set_module_property DISPLAY_NAME {Decodificador de encoder en cuadratura (libro, 38a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL cuadratura_avalon
add_fileset_file cuadratura_avalon.v VERILOG PATH ../rtl/cuadratura_avalon.v TOP_LEVEL_FILE
add_fileset_file cuadratura_ip.v VERILOG PATH ../rtl/cuadratura_ip.v
add_fileset_file cuadratura_fifo.v VERILOG PATH ../rtl/cuadratura_fifo.v
add_fileset_file cuadratura.v VERILOG PATH ../../rtl/cuadratura.v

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

add_interface aso_v avalon_streaming start
set_interface_property aso_v associatedClock clock
set_interface_property aso_v associatedReset reset
set_interface_property aso_v dataBitsPerSymbol 40
set_interface_property aso_v readyLatency 0
add_interface_port aso_v aso_v_data data Output 40
add_interface_port aso_v aso_v_valid valid Output 1
add_interface_port aso_v aso_v_ready ready Input 1

add_interface a conduit end
add_interface_port a coe_a a Input 1

add_interface b conduit end
add_interface_port b coe_b b Input 1

add_interface muestra conduit end
add_interface_port muestra coe_muestra muestra Input 1
