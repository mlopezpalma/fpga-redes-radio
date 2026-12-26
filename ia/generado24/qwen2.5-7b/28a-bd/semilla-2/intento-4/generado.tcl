set_param general.maxThreads 4

# Create the project and design
create_project kv260_project ./kv260_project -part xck26-sfvc784-2LV-c

create_bd_design "KV260_Design"

# Create Zynq UltraPS E with preset from board
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.PSU_VERSION "2.4" CONFIG.POWER_SOURCE "VCCPD18"] $ps
apply_bd_automation -rule xilinx.com:bd_templ:processor:1.0 -config {Processor_Type "zynq UltraPS E" Master_Slaves {{"M_AXI_HPM0_FPD" 32}}} [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_period 10 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
set_property CONFIG.C_PLL_TYPE "PLLE2" [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Create FFT IP
set fft_axi [create_ip -name fft_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name fft_axi_0]
set_property -dict [list CONFIG.fft_size {1024} CONFIG.fft_type {DFT}] $fft_axi
apply_bd_automation -rule xilinx.com:bd_templ:axi4s:1.0 -config {S_AXI {32 64}} [get_bd_cells fft_axi_0]
assign_bd_address [get_bd_addr_segs {fft_axi_0/S_AXI} -of_objects [get_bd_pins axi_interconnect_0/M00_ACLK]]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_TDATA_WIDTH {64} CONFIG.M_AXIS_TDATA_WIDTH {32} CONFIG.scatter_gather {false}] $axi_dma_0
apply_bd_automation -rule xilinx.com:bd_templ:axi_dma:1.0 -config {S_ASIx {S_AXI_HP0_FPD 32}} [get_bd_cells axi_dma_0]
assign_bd_address [get_bd_addr_segs {axi_dma_0/S_AXI} -of_objects [get_bd_pins axi_interconnect_0/M01_ACLK]]
assign_bd_address [get_bd_addr_segs {fft_axi_0/S_AXI} -of_objects [get_bd_pins axi_dma_0/M_AXI_SG]]

# Connect AXI DMA to FFT IP
connect_bd_intf_net [get_bd_intf_pins fft_axi_0/s_axis_x] [get_bd_intf_pins axi_dma_0/s_AXIS_TDATA]
connect_bd_intf_net [get_bd_intf_pins fft_axi_0/m_axis_y] [get_bd_intf_pins axi_dma_0/m_AXIS_TDATA]

# Create Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Create SmartConnect for PS and DMA
apply_bd_automation -rule xilinx.com:bd_templ:axi4s:1.0 -config {S_AXI {32 64}} [get_bd_cells axi_interconnect_0]
assign_bd_address [get_bd_addr_segs {axi_dma_0/S_AXI} -of_objects [get_bd_pins proc_sys_reset_0/peripheral_aresetn]]

# Connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_interconnect -port s00_in_0 [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_0/in_0]
add_interconnect -port s01_in_0 [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_0/in_1]
connect_bd_intf_net [get_bd_intf_pins xlconcat_0/dout] [get_bd_intf_pins proc_sys_reset_0/peripheral_reset]

# Set clock and reset
set_property -dict [list CONFIG.clk0_source {zynq_ultra_ps_e_0/pl_clk0} CONFIG.reset0_source {proc_sys_reset_0/peripheral_aresetn}] $axi_dma_0

validate_bd_design
