# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 24a-sdram: componente de Platform Designer (Quartus) para sdram_avalon. No se ha ejecutado aquí
# (Quartus no está instalado): comprobar en Platform Designer.
package require -exact qsys 16.1
set_module_property NAME sdram_avalon
set_module_property DISPLAY_NAME {Controlador de SDRAM SDR de 32 bits (libro, 24a)}
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL sdram_avalon
add_fileset_file sdram_avalon.v VERILOG PATH ../rtl/sdram_avalon.v TOP_LEVEL_FILE
add_fileset_file sdram_ip.v VERILOG PATH ../rtl/sdram_ip.v
add_fileset_file sdram_fifo.v VERILOG PATH ../rtl/sdram_fifo.v
add_fileset_file sdram_ctrl.v VERILOG PATH ../../rtl/sdram_ctrl.v
add_parameter CL INTEGER 2
set_parameter_property CL HDL_PARAMETER true
add_parameter TRCD INTEGER 2
set_parameter_property TRCD HDL_PARAMETER true
add_parameter TRP INTEGER 2
set_parameter_property TRP HDL_PARAMETER true
add_parameter TRAS INTEGER 5
set_parameter_property TRAS HDL_PARAMETER true
add_parameter TRC INTEGER 6
set_parameter_property TRC HDL_PARAMETER true
add_parameter TRRD INTEGER 2
set_parameter_property TRRD HDL_PARAMETER true
add_parameter TWR INTEGER 2
set_parameter_property TWR HDL_PARAMETER true
add_parameter TRFC INTEGER 6
set_parameter_property TRFC HDL_PARAMETER true
add_parameter TMRD INTEGER 2
set_parameter_property TMRD HDL_PARAMETER true
add_parameter TREFI INTEGER 1560
set_parameter_property TREFI HDL_PARAMETER true
add_parameter TINIT INTEGER 20000
set_parameter_property TINIT HDL_PARAMETER true
add_parameter ABIERTA INTEGER 1
set_parameter_property ABIERTA HDL_PARAMETER true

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

add_interface asi_pet avalon_streaming end
set_interface_property asi_pet associatedClock clock
set_interface_property asi_pet associatedReset reset
set_interface_property asi_pet dataBitsPerSymbol 64
set_interface_property asi_pet readyLatency 0
add_interface_port asi_pet asi_pet_data data Input 64
add_interface_port asi_pet asi_pet_valid valid Input 1
add_interface_port asi_pet asi_pet_ready ready Output 1

add_interface aso_lec avalon_streaming start
set_interface_property aso_lec associatedClock clock
set_interface_property aso_lec associatedReset reset
set_interface_property aso_lec dataBitsPerSymbol 32
set_interface_property aso_lec readyLatency 0
add_interface_port aso_lec aso_lec_data data Output 32
add_interface_port aso_lec aso_lec_valid valid Output 1
add_interface_port aso_lec aso_lec_ready ready Input 1

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint avs
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq ins_irq_irq irq Output 1

add_interface sd_cs_n conduit end
add_interface_port sd_cs_n coe_sd_cs_n sd_cs_n Output 1

add_interface sd_ras_n conduit end
add_interface_port sd_ras_n coe_sd_ras_n sd_ras_n Output 1

add_interface sd_cas_n conduit end
add_interface_port sd_cas_n coe_sd_cas_n sd_cas_n Output 1

add_interface sd_we_n conduit end
add_interface_port sd_we_n coe_sd_we_n sd_we_n Output 1

add_interface sd_ba conduit end
add_interface_port sd_ba coe_sd_ba sd_ba Output 2

add_interface sd_a conduit end
add_interface_port sd_a coe_sd_a sd_a Output 11

add_interface sd_dqm conduit end
add_interface_port sd_dqm coe_sd_dqm sd_dqm Output 4

add_interface sd_dq_o conduit end
add_interface_port sd_dq_o coe_sd_dq_o sd_dq_o Output 32

add_interface sd_dq_oe conduit end
add_interface_port sd_dq_oe coe_sd_dq_oe sd_dq_oe Output 1

add_interface sd_dq_i conduit end
add_interface_port sd_dq_i coe_sd_dq_i sd_dq_i Input 32
