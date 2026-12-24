# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 39b-svpwm: componente de Platform Designer (Quartus) para svpwm_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME svpwm_avalon
set_module_property DISPLAY_NAME {Modulación vectorial SVPWM trifásica (libro, 39b)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL svpwm_avalon
add_fileset_file svpwm_avalon.v VERILOG PATH ../rtl/svpwm_avalon.v TOP_LEVEL_FILE
add_fileset_file svpwm_ip.v VERILOG PATH ../rtl/svpwm_ip.v
add_fileset_file svpwm_fifo.v VERILOG PATH ../rtl/svpwm_fifo.v
add_fileset_file svpwm.v VERILOG PATH ../../rtl/svpwm.v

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

add_interface asi_v avalon_streaming end
set_interface_property asi_v associatedClock clock
set_interface_property asi_v associatedReset reset
set_interface_property asi_v dataBitsPerSymbol 32
set_interface_property asi_v readyLatency 0
add_interface_port asi_v asi_v_data data Input 32
add_interface_port asi_v asi_v_valid valid Input 1
add_interface_port asi_v asi_v_ready ready Output 1

add_interface aso_c avalon_streaming start
set_interface_property aso_c associatedClock clock
set_interface_property aso_c associatedReset reset
set_interface_property aso_c dataBitsPerSymbol 40
set_interface_property aso_c readyLatency 0
add_interface_port aso_c aso_c_data data Output 40
add_interface_port aso_c aso_c_valid valid Output 1
add_interface_port aso_c aso_c_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface pwm_a conduit end
add_interface_port pwm_a coe_pwm_a pwm_a Output 1

add_interface pwm_b conduit end
add_interface_port pwm_b coe_pwm_b pwm_b Output 1

add_interface pwm_c conduit end
add_interface_port pwm_c coe_pwm_c pwm_c Output 1

add_interface portadora conduit end
add_interface_port portadora coe_portadora portadora Output 11
