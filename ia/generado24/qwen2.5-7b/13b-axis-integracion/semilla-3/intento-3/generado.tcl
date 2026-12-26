set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
update_ip_catalog

# Open the block design
open_bd_design [get_files kv260_dsgn.srcs/sources_1/bd/design_1/design_1.bd]

# Create Zynq Ultra PS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_u0
apply_board_preset [get_files [glob boards/*kv260_som*.xml]]

# Set clock and reset
set_property -dict [list CONFIG.PSU_USE_M_AXI_HPM_0_FPD {1} CONFIG.ACLK_FREQ_HZ {100000000}] [get_bd_cells zynq_u0]
create_bd_pin -dir O -type clk pl_clk0
create_bd_pin -dir O -type rst pl_reset0

# Create AXI SmartConnect for GANANCIA_IP
create_bd_cell -type ip -vlnv libro-fpga:libro:ganancia_axi:1.0 ganancia_u0
set_property IP_ARGS {S_AXI {aclk [get_ports pl_clk0]}} [get_filesets [current_fileset]]
set_property IP_ARGS {S_AXI {aresetn [get_bd_pins zynq_u0/pl_reset0)}} [get_filesets [current_fileset]]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.DMA_TYPE {0} CONFIG.S_AXIS_XT_DATA_WIDTH {16} CONFIG.M_AXIS_YT_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
create_bd_pin -dir O -type clk s_axis_x
create_bd_pin -dir I -type clk m_axis_y
create_bd_pin -dir O -type rst mm2s_introut
create_bd_pin -dir O -type rst s2mm_introut

# Connect to SmartConnect for DMA
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_sc_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM] [get_bd_intf_pins axi_sc_0/M_AXIS]

# Connect to PS
create_bd_pin -dir O -type clk s_axi_hp0_fpd_aclk
create_bd_pin -dir O -type rst s_axi_hp0_fpd_aresetn

connect_bd_net [get_bd_pins zynq_u0/pl_clk0] [get_bd_pins axi_sc_0/aclk]
connect_bd_net [get_bd_pins zynq_u0/pl_reset0/n] [get_bd_pins axi_sc_0/aresetn]

# Connect DMA to PS
connect_bd_net [get_bd_pins s_axi_hp0_fpd_aclk] [get_bd_pins axi_dma_0/S_AXI_HP0/aclk]
connect_bd_net [get_bd_pins s_axi_hp0_fpd_aresetn] [get_bd_pins axi_dma_0/S_AXI_HP0/aresetn]

# Create xlconcat for interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_intr
add_concat_port 0 mm2s_introut
add_concat_port 1 s2mm_introut

connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins concat_intr/In0]

# Validate the design
validate_bd_design
