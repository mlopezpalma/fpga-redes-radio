# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 44a-ddc: componente de Platform Designer (Quartus) para ddc_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME ddc_avalon
set_module_property DISPLAY_NAME {Receptor digital DDC (libro, 44a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL ddc_avalon
add_fileset_file ddc_avalon.v VERILOG PATH ../rtl/ddc_avalon.v TOP_LEVEL_FILE
add_fileset_file ddc_ip.v VERILOG PATH ../rtl/ddc_ip.v
add_fileset_file ddc_fifo.v VERILOG PATH ../rtl/ddc_fifo.v
add_fileset_file ddc.v VERILOG PATH ../../rtl/ddc.v
add_fileset_file nco.v VERILOG PATH ../../../43a-nco/rtl/nco.v
add_fileset_file cic_dec.v VERILOG PATH ../../../29a-cic/rtl/cic_dec.v
add_fileset_file fir_ts.v VERILOG PATH ../../../26a-fir/rtl/fir_ts.v
add_fileset_file ddc_comp.hex OTHER PATH ../../rtl/ddc_comp.hex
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

add_interface aso_y avalon_streaming start
set_interface_property aso_y associatedClock clock
set_interface_property aso_y associatedReset reset
set_interface_property aso_y dataBitsPerSymbol 40
set_interface_property aso_y readyLatency 0
add_interface_port aso_y aso_y_data data Output 40
add_interface_port aso_y aso_y_valid valid Output 1
add_interface_port aso_y aso_y_ready ready Input 1

add_interface x conduit end
add_interface_port x coe_x x Input 12
