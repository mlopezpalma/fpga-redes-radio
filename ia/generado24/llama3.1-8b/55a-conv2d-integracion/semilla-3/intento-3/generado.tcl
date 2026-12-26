# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project based on the Kria KV260 board part
create_project -name my_project -part xck26-sfvc784-2LV-c -board_part xilinx.com:kv260_som:part0:1.4 kv260_som_0

# Create a Zynq UltraPS block with the preset for the board
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} CONFIG.PS_S_AXI_ADDR_WIDTH {32}] $zynq_ultra_ps_e_0

# Create a clock and reset block for the PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7 proc_sys_reset_0
set_property -dict [list CONFIG.C_RESET_IS ACTIVE] $proc_sys_reset_0

# Create a SmartConnect block to connect the PS with the AXI4-Lite slaves
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 smartconnect_0

# Create a CNN-Axi IP block with S_AXIS_PIX of 8 bits and TUSER set to start-of-image, and M_AXIS_CAR of 64 bits
create_bd_cell -type ip -vlnv libro-fpga:libro:cnn_axi:1.0 cnn_axi_0
set_property -dict [list CONFIG.C_S_AXIS_pix_data_width {8} CONFIG.C_M_AXIS_car_data_width {64}] $cnn_axi_0

# Create an AXI DMA block without Scatter Gather, with MM2S of 8 bits to S_AXIS_PIX and S2MM of 64 bits from M_AXIS_CAR
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:2.17 axidma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {8} CONFIG.S2MM_DATA_WIDTH {64}] $axidma_0

# Create an Axis Subset Converter block to add TUSER=1 in the first word of each transfer from MM2S
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.17 axis_subset_converter_0

# Connect M_AXI_MM2S and M_AXI_S2MM to S_AXI_HP0_FPD
connect_bd_net [get_bd_nets M_AXI_MM2S] [get_bd_pins smartconnect_0/M00_AXI_ACLK]
connect_bd_net [get_bd_nets M_AXI_S2MM] [get_bd_pins smartconnect_0/S00_AXI_ACLK]

# Create an XLConcat block to generate a single interrupt signal from the CNN-Axi and DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Assign addresses to the blocks
assign_bd_address [get_bd_cells proc_sys_reset_0]
assign_bd_address [get_bd_cells smartconnect_0]

# Validate the design without errors or critical warnings
validate_bd_design -design my_project -run_all -no_error_limit 0 -no_critical_limit 0

# Save the design
write_bd_tcl -force my_project.tcl
