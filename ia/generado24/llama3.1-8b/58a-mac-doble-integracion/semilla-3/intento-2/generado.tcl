# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new design based on the Kria KV260 board part
create_bd_design -name kv260_design
add_bd_interface -interface ps7_ethernet_axi axi_hp0_fpd
add_bd_interface -interface ps7_saxigtp axi_hp0_fpd
set_property -dict [list CONFIG.PART {xck26-sfvc784-2LV-c}] $kv260_design

# Create a Zynq UltraPS block with the preset for the Kria KV260 board
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:9.6 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS7_FPD_NUM_LITE_AXIS {2} CONFIG.PS7_FPD_AXI_DATA_WIDTH {32}] $zynq_ultra_ps_e_0

# Create a clock and reset block
proc_sys_reset ps_0

# Connect the PS to the slaves via SmartConnect
smartconnect -slave axi_hp0_fpd_0 -master zynq_ultra_ps_e_0/m_axi_hpm0_fpd

# Create a MAC double axis IP with 24-bit s_axis_trio and 16-bit m_axis_y
create_bd_cell -type ip -vlnv libro-fpga:libro:mac_doble_axi:1.0 mac_doble_axi_0
set_property -dict [list CONFIG.s_axis_trio_AXIM_WIDTH {24} CONFIG.s_axis_trio_TUSER_WIDTH {1} CONFIG.m_axis_y_AXIM_WIDTH {16}] $mac_doble_axi_0

# Create an AXI DMA without Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:2.17 axidma_0

# Connect the s_axis_trio to the MM2S of the AXI DMA via Axis Subset Converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1 axis_subset_converter_0
connect_bd_net -net [get_bd_ports M_AXI_MM2S] [get_bd_pins axidma_0/S_AXIS]
set_property -dict [list CONFIG.SEL {24}] $axis_subset_converter_0

# Connect the m_axis_y to the S2MM of the AXI DMA via Axis Subset Converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1 axis_subset_converter_1
connect_bd_net -net [get_bd_ports M_AXI_S2MM] [get_bd_pins axidma_0/M_AXIS]
set_property -dict [list CONFIG.SEL {15}] $axis_subset_converter_1

# Create an XLConcat to generate the interrupt signal
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net -net [get_bd_ports pl_ps_irq0] [get_bd_pins xlconcat_0/I0]

# Set clock and reset properties
set_property -dict [list CONFIG.PL_CLK0_FREQ {100} CONFIG.PL_PS_IRQ0 {1}] $kv260_design

# Assign addresses using assign_bd_address
assign_bd_address

# Validate the design without errors or critical warnings
validate_bd_design -flow {Vivado Synthesis} -design kv260_design -name {kv260_design}
