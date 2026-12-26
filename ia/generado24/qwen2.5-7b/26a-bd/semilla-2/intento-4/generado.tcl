set_param general.maxThreads 4
create_project -force kv260_fpga kv260_fpga -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
update_compile_order -fileset sources_1
create_bd_design design_1
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_fileset]
apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 ps
set_property -dict [list CONFIG.PSU_VERSION STRING "xilinx.com:ps:zynq_ultra_ps_e:3.3" CONFIG.PSU_CLK50 {100}MHz] [get_bd_cells ps]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc
create_bd_pin -dir O -from 3 -to 0 interrupt
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps_reset
read_ip [lindex $argv 0]
update_compile_order -fileset sources_1
create_bd_design design_1
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_fileset]
apply_board_preset
create_bd_cell -type ip -vlnv libro-fpga:libro:fir_axi:1.0 fir
set_property CONFIG.DMA_M2S [get_ips fir] false
set_property CONFIG.M_AXIS_MM2S_WIDTH 16 [get_ips fir]
set_property CONFIG.S_AXIS_S2MM_WIDTH 16 [get_ips fir]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma
set_property -dict [list M_AXIS_MM2S_DATA_WIDTH 16 S_AXIS_S2MM_DATA_WIDTH 16] [get_bd_cells axi_dma]
create_bd_pin -dir O s_axis_x
create_bd_pin -dir I m_axis_y
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc2ps
set_property S_AXI_HP0_FPD [get_bd_pins ps/M_AXI_HPM0_FPD] [get_bd_pins fir/S_AXI]
set_property M_AXI [get_bd_pins fir/M_AXI] [get_bd_pins axi_dma/M_AXI_MM2S]
set_property M_AXI [get_bd_pins fir/M_AXIS] [get_bd_pins axi_dma/M_AXI_S2MM]
set_property S_AXI_HP0_FPD [get_bd_pins ps/M_AXI_HPM0_FPD] [get_bd_pins axi_dma/S_AXI_HP0]
create_bd_pin -dir O mm2s_introut
create_bd_pin -dir O s2mm_introut
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat
connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_pins fir/clk]
connect_bd_net [get_bd_pins ps/peripheral_aresetn] [get_bd_pins fir/arst_n]
connect_bd_net [get_bd_pins sc/S_AXI_HP0] [get_bd_pins axi_dma/M_AXI_MM2S]
connect_bd_net [get_bd_pins sc2ps/S_AXI_HP0] [get_bd_pins axi_dma/M_AXI_S2MM]
connect_bd_net [get_bd_pins axi_dma/mm2s_introut] [get_bd_pin xlconcat/in0]
connect_bd_net [get_bd_pins axi_dma/s2mm_introut] [get_bd_pin xlconcat/in1]
connect_bd_net [get_bd_pin xlconcat/dout] [get_bd_pin ps/pl_ps_irq0]
validate_bd_design
