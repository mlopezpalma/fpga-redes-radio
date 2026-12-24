# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 25b-adc-paralelo: componente de Platform Designer (Quartus) para adc_paralelo_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME adc_paralelo_avalon
set_module_property DISPLAY_NAME {Interfaz de ADC paralelo (libro, 25b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL adc_paralelo_avalon
add_fileset_file adc_paralelo_avalon.v VERILOG PATH ../rtl/adc_paralelo_avalon.v TOP_LEVEL_FILE
add_fileset_file adc_paralelo_ip.v VERILOG PATH ../rtl/adc_paralelo_ip.v
add_fileset_file adc_paralelo_fifo.v VERILOG PATH ../rtl/adc_paralelo_fifo.v
add_fileset_file adc_paralelo.v VERILOG PATH ../../rtl/adc_paralelo.v
add_parameter DIV INTEGER 2
set_parameter_property DIV HDL_PARAMETER true
add_parameter BINARIO INTEGER 1
set_parameter_property BINARIO HDL_PARAMETER true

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

add_interface aso_muestra avalon_streaming start
set_interface_property aso_muestra associatedClock clock
set_interface_property aso_muestra associatedReset reset
set_interface_property aso_muestra dataBitsPerSymbol 16
set_interface_property aso_muestra readyLatency 0
add_interface_port aso_muestra aso_muestra_data data Output 16
add_interface_port aso_muestra aso_muestra_valid valid Output 1
add_interface_port aso_muestra aso_muestra_ready ready Input 1

add_interface aso_suma avalon_streaming start
set_interface_property aso_suma associatedClock clock
set_interface_property aso_suma associatedReset reset
set_interface_property aso_suma dataBitsPerSymbol 16
set_interface_property aso_suma readyLatency 0
add_interface_port aso_suma aso_suma_data data Output 16
add_interface_port aso_suma aso_suma_valid valid Output 1
add_interface_port aso_suma aso_suma_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface d_adc conduit end
add_interface_port d_adc coe_d_adc d_adc Input 12

add_interface otr conduit end
add_interface_port otr coe_otr otr Input 1

add_interface adc_clk conduit end
add_interface_port adc_clk coe_adc_clk adc_clk Output 1
