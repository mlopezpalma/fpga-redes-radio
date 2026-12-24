# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 33c-captura-dvp: componente de Platform Designer (Quartus) para captura_dvp_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME captura_dvp_avalon
set_module_property DISPLAY_NAME {Captura del puerto DVP de una cámara (libro, 33c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL captura_dvp_avalon
add_fileset_file captura_dvp_avalon.v VERILOG PATH ../rtl/captura_dvp_avalon.v TOP_LEVEL_FILE
add_fileset_file captura_dvp_ip.v VERILOG PATH ../rtl/captura_dvp_ip.v
add_fileset_file captura_dvp_fifo.v VERILOG PATH ../rtl/captura_dvp_fifo.v
add_fileset_file captura.v VERILOG PATH ../../rtl/captura.v
add_parameter Y_IMPAR INTEGER 1
set_parameter_property Y_IMPAR HDL_PARAMETER true

add_interface clock clock end
add_interface_port clock clk clk Input 1
add_interface reset reset end
set_interface_property reset associatedClock clock
set_interface_property reset synchronousEdges BOTH
add_interface_port reset reset reset Input 1

add_interface clock_pclk clock end
add_interface_port clock_pclk pclk clk Input 1
add_interface reset_pclk reset end
set_interface_property reset_pclk associatedClock clock_pclk
set_interface_property reset_pclk synchronousEdges BOTH
add_interface_port reset_pclk pclk_reset reset Input 1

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
set_interface_property aso_y associatedClock clock_pclk
set_interface_property aso_y associatedReset reset_pclk
set_interface_property aso_y dataBitsPerSymbol 8
set_interface_property aso_y readyLatency 0
add_interface_port aso_y aso_y_data data Output 8
add_interface_port aso_y aso_y_valid valid Output 1
add_interface_port aso_y aso_y_ready ready Input 1
add_interface_port aso_y aso_y_channel channel Output 1

add_interface vsync conduit end
add_interface_port vsync coe_vsync vsync Input 1

add_interface href conduit end
add_interface_port href coe_href href Input 1

add_interface d conduit end
add_interface_port d coe_d d Input 8
