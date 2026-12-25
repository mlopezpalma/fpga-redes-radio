# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Add the board preset
apply_board_preset -board_part {xilinx.com:kv260_som:part0:1.4}

# Create a zynq_ultra_ps_e block with 100 MHz clock and 32-bit AXI bus
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.9.2 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_CLK_FREQ {100} CONFIG.PS_M_AXI_DATA_WIDTH {32}] $zynq_ultra_ps_e_0

# Create a M_AXIS_HPM0_FPD block with 32-bit AXI bus
create_bd_cell -type ip -vlnv xilinx.com:ip:M_AXIS_HPM0_FPD:2.1 M_AXIS_HPM0_FPD_0
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] $M_AXIS_HPM0_FPD_0

# Create a media_exp_axi block with AXI SmartConnect and Processor System Reset
create_bd_cell -type ip -vlnv libro-fpga:libro:media_exp_axi:1.0 media_exp_axi_0
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32} CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {Processor_System_Reset}] $media_exp_axi_0

# Create an AXI DMA block with 32-bit AXI bus and Scatter-Gather disabled
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_0
set_property -dict [list CONFIG.M_AXIS_MM2S_DATA_WIDTH {32} CONFIG.S_AXIS_S2MM_DATA_WIDTH {32} CONFIG.SG_ENABLE {0}] $axidma_0

# Create a xlconcat block for the DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Assign addresses to the blocks
assign_bd_address [get_bd_cells zynq_ultra_ps_e_0]
assign_bd_address [get_bd_cells M_AXIS_HPM0_FPD_0]
assign_bd_address [get_bd_cells media_exp_axi_0]
assign_bd_address [get_bd_cells axidma_0]

# Validate the design
validate_bd_design

# Save the design
save_bd_design
