# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 55a-conv2d: componente de Platform Designer (Quartus) para cnn_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME cnn_avalon
set_module_property DISPLAY_NAME {Extractor convolucional de MNIST (libro, 55a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL cnn_avalon
add_fileset_file cnn_avalon.v VERILOG PATH ../rtl/cnn_avalon.v TOP_LEVEL_FILE
add_fileset_file cnn_ip.v VERILOG PATH ../rtl/cnn_ip.v
add_fileset_file cnn_fifo.v VERILOG PATH ../rtl/cnn_fifo.v
add_fileset_file ventana3x3.v VERILOG PATH ../../../33a-sobel/rtl/ventana3x3.v
add_fileset_file conv3x3.v VERILOG PATH ../../rtl/conv3x3.v
add_fileset_file maxpool2.v VERILOG PATH ../../rtl/maxpool2.v
add_fileset_file cnn.v VERILOG PATH ../../rtl/cnn.v
add_fileset_file c1_pesos.hex OTHER PATH ../../rtl/c1_pesos.hex
add_fileset_file c1_req.hex OTHER PATH ../../rtl/c1_req.hex
add_fileset_file c2_pesos.hex OTHER PATH ../../rtl/c2_pesos.hex
add_fileset_file c2_req.hex OTHER PATH ../../rtl/c2_req.hex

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

add_interface asi_pix avalon_streaming end
set_interface_property asi_pix associatedClock clock
set_interface_property asi_pix associatedReset reset
set_interface_property asi_pix dataBitsPerSymbol 8
set_interface_property asi_pix readyLatency 0
add_interface_port asi_pix asi_pix_data data Input 8
add_interface_port asi_pix asi_pix_valid valid Input 1
add_interface_port asi_pix asi_pix_ready ready Output 1
add_interface_port asi_pix asi_pix_channel channel Input 1

add_interface aso_car avalon_streaming start
set_interface_property aso_car associatedClock clock
set_interface_property aso_car associatedReset reset
set_interface_property aso_car dataBitsPerSymbol 64
set_interface_property aso_car readyLatency 0
add_interface_port aso_car aso_car_data data Output 64
add_interface_port aso_car aso_car_valid valid Output 1
add_interface_port aso_car aso_car_ready ready Input 1
add_interface_port aso_car aso_car_startofpacket startofpacket Output 1
add_interface_port aso_car aso_car_endofpacket endofpacket Output 1
add_interface_port aso_car aso_car_channel channel Output 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1
