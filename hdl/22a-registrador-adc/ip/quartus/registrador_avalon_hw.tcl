# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 22a-registrador-adc: componente de Platform Designer (Quartus) para registrador_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME registrador_avalon
set_module_property DISPLAY_NAME {Registrador de un ADC SPI (libro, 22a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL registrador_avalon
add_fileset_file registrador_avalon.v VERILOG PATH ../rtl/registrador_avalon.v TOP_LEVEL_FILE
add_fileset_file registrador_ip.v VERILOG PATH ../rtl/registrador_ip.v
add_fileset_file registrador_puente.v VERILOG PATH ../rtl/registrador_puente.v
add_fileset_file captura_regs.v VERILOG PATH ../../rtl/captura_regs.v
add_fileset_file captura_spi.v VERILOG PATH ../../rtl/captura_spi.v
add_fileset_file captura_adc.v VERILOG PATH ../../rtl/captura_adc.v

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

add_interface aso_m_axis avalon_streaming start
set_interface_property aso_m_axis associatedClock clock
set_interface_property aso_m_axis associatedReset reset
set_interface_property aso_m_axis dataBitsPerSymbol 16
set_interface_property aso_m_axis readyLatency 0
add_interface_port aso_m_axis aso_m_axis_data data Output 16
add_interface_port aso_m_axis aso_m_axis_valid valid Output 1
add_interface_port aso_m_axis aso_m_axis_ready ready Input 1
add_interface_port aso_m_axis aso_m_axis_startofpacket startofpacket Output 1
add_interface_port aso_m_axis aso_m_axis_endofpacket endofpacket Output 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface adc_cs_n conduit end
add_interface_port adc_cs_n coe_adc_cs_n adc_cs_n Output 1

add_interface adc_sclk conduit end
add_interface_port adc_sclk coe_adc_sclk adc_sclk Output 1

add_interface adc_sdo conduit end
add_interface_port adc_sdo coe_adc_sdo adc_sdo Input 1
