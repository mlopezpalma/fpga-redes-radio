# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 54a-motor-red: componente de Platform Designer (Quartus) para motor_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME motor_avalon
set_module_property DISPLAY_NAME {Motor de red densa programable (libro, 54a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL motor_avalon
add_fileset_file motor_avalon.v VERILOG PATH ../rtl/motor_avalon.v TOP_LEVEL_FILE
add_fileset_file motor_ip.v VERILOG PATH ../rtl/motor_ip.v
add_fileset_file motor_fifo.v VERILOG PATH ../rtl/motor_fifo.v
add_fileset_file motor.v VERILOG PATH ../../rtl/motor.v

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

add_interface asi_img avalon_streaming end
set_interface_property asi_img associatedClock clock
set_interface_property asi_img associatedReset reset
set_interface_property asi_img dataBitsPerSymbol 64
set_interface_property asi_img readyLatency 0
add_interface_port asi_img asi_img_data data Input 64
add_interface_port asi_img asi_img_valid valid Input 1
add_interface_port asi_img asi_img_ready ready Output 1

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

add_interface mem_pide conduit end
add_interface_port mem_pide coe_mem_pide mem_pide Output 1

add_interface mem_dir conduit end
add_interface_port mem_dir coe_mem_dir mem_dir Output 20

add_interface mem_lon conduit end
add_interface_port mem_lon coe_mem_lon mem_lon Output 8

add_interface mem_acepta conduit end
add_interface_port mem_acepta coe_mem_acepta mem_acepta Input 1

add_interface mem_val conduit end
add_interface_port mem_val coe_mem_val mem_val Input 1

add_interface mem_dato conduit end
add_interface_port mem_dato coe_mem_dato mem_dato Input 64
