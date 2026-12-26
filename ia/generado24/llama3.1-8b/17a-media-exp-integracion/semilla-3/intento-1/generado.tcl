# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -dir ./kv260_design -force -part xck26-sfvc784-2LV-c

# Source the Vivado design environment
source ./ip_vivado.py

# Set the IP repository directory
set ip_dir [file dirname [info script]]

# Create a new block design
create_bd_design -name kv260_design

# Add the Zynq UltraPS IP
add_bd_cell -type ipi zynq_ultra_ps_e -refdesign xilinx.com:zynq_ultra_ps_e:1.2

# Configure the Zynq UltraPS IP with apply_board_preset
set_property -dict [list APPLY_BOARD_PRESET true] [get_bd_cells zynq_ultra_ps_e]

# Add a 32-bit M_AXI_HPM0_FPD port
add_bd_interconnect_port -type axi4-master -where { [get_bd_cells zynq_ultra_ps_e] } -ref_name m_axi_hpm0_fpd

# Set the clock frequency of pl_clk0 to 100 MHz
set_property -dict [list CLOCK_HZ {100000000} CLOCKOUT_HZ {100000000}] [get_bd_pins pl_clk0]

# Add an AXI Media Exp IP from the libro-fpga library
add_bd_cell -type ipi libro-fpga:libro:media_exp_axi:1.0 -ref_name media_exp_axi

# Configure the AXI Media Exp IP with s_axi connected to PS through AXI SmartConnect
set_property -dict [list S_AXI {axi_smartconnect_0}] [get_bd_pins media_exp_axi/s_axi_aclk]
set_property -dict [list ACLK {pl_clk0}] [get_bd_pins axi_smartconnect_0/aclk]

# Add a Processor System Reset to the AXI Media Exp IP
add_bd_cell -type ipi xilinx.com:proc_sys_reset:1.5 -ref_name psu_reset_sync

# Configure the AXI Media Exp IP with aresetn connected to PSU Reset Sync
set_property -dict [list ARESETN {psu_reset_sync/aresetn}] [get_bd_pins media_exp_axi/s_axi_aresetn]

# Add an AXI DMA 7.1 IP without Scatter-Gather
add_bd_cell -type ipi xilinx.com:axidma:7.1 -ref_name axidma_0

# Configure the AXI DMA with M_AXIS_MM2S connected to s_axis_x and m_axis_y connected to S_AXIS_S2MM
set_property -dict [list M_AXIS_MM2S {s_axis_x}] [get_bd_pins axidma_0/M_AXIS_MM2S]
set_property -dict [list M_AXIS_S2MM {m_axis_y}] [get_bd_pins axidma_0/M_AXIS_S2MM]

# Add a SmartConnect to connect the AXI DMA to S_AXI_HP0_FPD
add_bd_cell -type ipi xilinx.com:axi_smartconnect:1.5 -ref_name smartconnect_dma

# Configure the SmartConnect with s_axi connected to S_AXI_HP0_FPD and aclk connected to pl_clk0
set_property -dict [list S_AXI {S_AXI_HP0_FPD}] [get_bd_pins axidma_0/s_axi_aclk]
set_property -dict [list ACLK {pl_clk0}] [get_bd_pins smartconnect_dma/aclk]

# Add an xlconcat to connect the two DMA interrupts
add_bd_cell -type ipi xilinx.com:xlconcat:2.1 -ref_name xlconcat_0

# Configure the xlconcat with inputs connected to the two DMA interrupt signals
set_property -dict [list IN1 {axidma_0/interrupt}] [get_bd_pins xlconcat_0/I1]
set_property -dict [list IN2 {axidma_0/interrupt}] [get_bd_pins xlconcat_0/I2]

# Configure the Zynq UltraPS IP with interrupts connected to pl_ps_irq0
set_property -dict [list INTERRUPTS {xlconcat_0/dout]} [get_bd_cells zynq_ultra_ps_e]

# Assign addresses to the design
assign_bd_address

# Validate the design
validate_bd_design
