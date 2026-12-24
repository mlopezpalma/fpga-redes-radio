# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 32c-dvi-patron: componente de Platform Designer (Quartus) para dvi_patron_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME dvi_patron_avalon
set_module_property DISPLAY_NAME {Generador de patrón DVI (libro, 32c)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL dvi_patron_avalon
add_fileset_file dvi_patron_avalon.v VERILOG PATH ../rtl/dvi_patron_avalon.v TOP_LEVEL_FILE
add_fileset_file dvi_patron_ip.v VERILOG PATH ../rtl/dvi_patron_ip.v
add_fileset_file vga_timing.v VERILOG PATH ../../../32a-vga-timing/rtl/vga_timing.v
add_fileset_file tmds.v VERILOG PATH ../../../32b-tmds/rtl/tmds.v
add_fileset_file patron.v VERILOG PATH ../../rtl/patron.v
add_fileset_file dvi_patron.v VERILOG PATH ../../rtl/dvi_patron.v
add_parameter H_ACT INTEGER 640
set_parameter_property H_ACT HDL_PARAMETER true
add_parameter H_FP INTEGER 16
set_parameter_property H_FP HDL_PARAMETER true
add_parameter H_SYNC INTEGER 96
set_parameter_property H_SYNC HDL_PARAMETER true
add_parameter H_BP INTEGER 48
set_parameter_property H_BP HDL_PARAMETER true
add_parameter V_ACT INTEGER 480
set_parameter_property V_ACT HDL_PARAMETER true
add_parameter V_FP INTEGER 10
set_parameter_property V_FP HDL_PARAMETER true
add_parameter V_SYNC INTEGER 2
set_parameter_property V_SYNC HDL_PARAMETER true
add_parameter V_BP INTEGER 33
set_parameter_property V_BP HDL_PARAMETER true
add_parameter H_POL INTEGER 0
set_parameter_property H_POL HDL_PARAMETER true
add_parameter V_POL INTEGER 0
set_parameter_property V_POL HDL_PARAMETER true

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

add_interface tmds0 conduit end
add_interface_port tmds0 coe_tmds0 tmds0 Output 10

add_interface tmds1 conduit end
add_interface_port tmds1 coe_tmds1 tmds1 Output 10

add_interface tmds2 conduit end
add_interface_port tmds2 coe_tmds2 tmds2 Output 10
