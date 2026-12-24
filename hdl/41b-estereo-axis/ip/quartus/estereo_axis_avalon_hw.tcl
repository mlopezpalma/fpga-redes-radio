# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 41b-estereo-axis: componente de Platform Designer (Quartus) para estereo_axis_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME estereo_axis_avalon
set_module_property DISPLAY_NAME {Acelerador estéreo con AXI (libro, 41b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL estereo_axis_avalon
add_fileset_file estereo_axis_avalon.v VERILOG PATH ../rtl/estereo_axis_avalon.v TOP_LEVEL_FILE
add_fileset_file estereo_axis_ip.v VERILOG PATH ../rtl/estereo_axis_ip.v
add_fileset_file estereo_axis_puente.v VERILOG PATH ../rtl/estereo_axis_puente.v
add_fileset_file ventana3x3.v VERILOG PATH ../../../33a-sobel/rtl/ventana3x3.v
add_fileset_file estereo_sad.v VERILOG PATH ../../../41a-estereo-sad/rtl/estereo_sad.v
add_fileset_file estereo_axis.v VERILOG PATH ../../rtl/estereo_axis.v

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
set_interface_property avs readLatency 0
set_interface_property avs readWaitTime 0
set_interface_property avs writeWaitTime 0
set_interface_property avs maximumPendingReadTransactions 0
add_interface_port avs avs_address address Input 3
add_interface_port avs avs_read read Input 1
add_interface_port avs avs_write write Input 1
add_interface_port avs avs_writedata writedata Input 32
add_interface_port avs avs_byteenable byteenable Input 4
add_interface_port avs avs_readdata readdata Output 32
add_interface_port avs avs_waitrequest waitrequest Output 1

add_interface asi_par avalon_streaming end
set_interface_property asi_par associatedClock clock
set_interface_property asi_par associatedReset reset
set_interface_property asi_par dataBitsPerSymbol 16
set_interface_property asi_par readyLatency 0
add_interface_port asi_par asi_par_data data Input 16
add_interface_port asi_par asi_par_valid valid Input 1
add_interface_port asi_par asi_par_ready ready Output 1
add_interface_port asi_par asi_par_startofpacket startofpacket Input 1
add_interface_port asi_par asi_par_endofpacket endofpacket Input 1

add_interface aso_disp avalon_streaming start
set_interface_property aso_disp associatedClock clock
set_interface_property aso_disp associatedReset reset
set_interface_property aso_disp dataBitsPerSymbol 16
set_interface_property aso_disp readyLatency 0
add_interface_port aso_disp aso_disp_data data Output 16
add_interface_port aso_disp aso_disp_valid valid Output 1
add_interface_port aso_disp aso_disp_ready ready Input 1
add_interface_port aso_disp aso_disp_startofpacket startofpacket Output 1
add_interface_port aso_disp aso_disp_endofpacket endofpacket Output 1
