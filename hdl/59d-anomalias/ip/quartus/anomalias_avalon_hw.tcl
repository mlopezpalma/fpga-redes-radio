# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 59d-anomalias: componente de Platform Designer (Quartus) para anomalias_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME anomalias_avalon
set_module_property DISPLAY_NAME {Detector de anomalías de un robot (libro, 59d)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL anomalias_avalon
add_fileset_file anomalias_avalon.v VERILOG PATH ../rtl/anomalias_avalon.v TOP_LEVEL_FILE
add_fileset_file anomalias_ip.v VERILOG PATH ../rtl/anomalias_ip.v
add_fileset_file anomalias_fifo.v VERILOG PATH ../rtl/anomalias_fifo.v
add_fileset_file kalman.v VERILOG PATH ../../../40b-kalman/rtl/kalman.v
add_fileset_file clasificador.v VERILOG PATH ../../../31c-clasificador/rtl/clasificador.v
add_fileset_file anomalias.v VERILOG PATH ../../rtl/anomalias.v
add_fileset_file pesos1.hex OTHER PATH ../../rtl/pesos1.hex
add_fileset_file pesos2.hex OTHER PATH ../../rtl/pesos2.hex
add_fileset_file sesgos1.hex OTHER PATH ../../rtl/sesgos1.hex
add_fileset_file sesgos2.hex OTHER PATH ../../rtl/sesgos2.hex
add_fileset_file red.vh OTHER PATH ../../rtl/red.vh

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

add_interface asi_imu avalon_streaming end
set_interface_property asi_imu associatedClock clock
set_interface_property asi_imu associatedReset reset
set_interface_property asi_imu dataBitsPerSymbol 48
set_interface_property asi_imu readyLatency 0
add_interface_port asi_imu asi_imu_data data Input 48
add_interface_port asi_imu asi_imu_valid valid Input 1
add_interface_port asi_imu asi_imu_ready ready Output 1

add_interface aso_res avalon_streaming start
set_interface_property aso_res associatedClock clock
set_interface_property aso_res associatedReset reset
set_interface_property aso_res dataBitsPerSymbol 48
set_interface_property aso_res readyLatency 0
add_interface_port aso_res aso_res_data data Output 48
add_interface_port aso_res aso_res_valid valid Output 1
add_interface_port aso_res aso_res_ready ready Input 1

add_interface aso_cls avalon_streaming start
set_interface_property aso_cls associatedClock clock
set_interface_property aso_cls associatedReset reset
set_interface_property aso_cls dataBitsPerSymbol 32
set_interface_property aso_cls readyLatency 0
add_interface_port aso_cls aso_cls_data data Output 32
add_interface_port aso_cls aso_cls_valid valid Output 1
add_interface_port aso_cls aso_cls_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
