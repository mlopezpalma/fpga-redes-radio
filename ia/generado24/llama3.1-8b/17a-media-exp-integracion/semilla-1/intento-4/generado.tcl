# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Create the board design
create_bd_design -name kv260_som_design

# Add the processing_system7 block with 100 MHz clock and 32-bit AXI bus
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0
set_property -dict [list CONFIG.PS_CLK_FREQ {100} CONFIG.PS_M_AXI_DATA_WIDTH {32}] $processing_system7_0

# Add the M_AXIS_HPM0_FPD block with 32-bit AXI bus
create_bd_cell -type ip -vlnv xilinx.com:ip:M_AXIS_HPM0_FPD:2.1 M_AXIS_HPM0_FPD_0
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] $M_AXIS_HPM0_FPD_0

# Add the media_exp_axi block with AXI SmartConnect and Processor System Reset
create_bd_cell -type ip -vlnv libro-fpga:libro:media_exp_axi:1.0 media_exp_axi_0
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32} CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {Processor_System_Reset}] $media_exp_axi_0

# Add the AXI DMA block with 32-bit AXI bus and Scatter-Gather disabled
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_0
set_property -dict [list CONFIG.M_AXIS_MM2S_DATA_WIDTH {32} CONFIG.S_AXIS_S2MM_DATA_WIDTH {32} CONFIG.SG_ENABLE {0}] $axidma_0

# Add the xlconcat block for the DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Connect the blocks
connect_bd_net [get_bd_pins processing_system7_0/M_AXI_HPM0_FPD] [get_bd_pins M_AXIS_HPM0_FPD_0/M_AXI]
connect_bd_net [get_bd_pins media_exp_axi_0/s_axi] [get_bd_pins xlconcat_0/In1]
connect_bd_net [get_bd_pins axidma_0/m_axis_mm2s] [get_bd_pins media_exp_axi_0/s_axis_x]

# Assign addresses to the blocks
assign_bd_address [get_bd_cells processing_system7_0]
assign_bd_address [get_bd_cells M_AXIS_HPM0_FPD_0]
assign_bd_address [get_bd_cells media_exp_axi_0]
assign_bd_address [get_bd_cells axidma_0]

# Validate the design
validate_bd_design

# Save the design
save_bd_design
