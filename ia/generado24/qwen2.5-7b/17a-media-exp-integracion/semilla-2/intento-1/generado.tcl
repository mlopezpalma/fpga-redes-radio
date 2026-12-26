set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
read_ip ${ip_dir}/libro-fpga/libro/media_exp_axi/1.0
assign_bd_address -address_block /media_exp_axi_0/S_AXI
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property apply_board_preset [get_bd_cells zynq_ultra_ps_e_0] TRUE
set_property C_M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
create_bd_pin -dir O -type clk pl_clk0
create_bd_pin -dir O -type rst ps_resetn
set_property -dict [list CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {ps_resetn}] [get_bd_intf_pins media_exp_axi_0/S_AXI]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property S_AXIS_MM2S_TDATA_NUM_BYTES 4 [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
set_property M_AXIS_S2MM_TDATA_NUM_BYTES 4 [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_0
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0] [get_bd_intf_pins sc_0/S_AXI_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL] [get_bd_intf_pins sc_0/M_AXI_0]
create_bd_pin -dir O -type interrupt pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_concat_port in0 [get_bd_pins axi_dma_0/interrupt]
add_concat_port in1 [get_bd_pins axi_dma_1/interrupt]
connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins xlconcat_0/Int_out]
validate_bd_design
