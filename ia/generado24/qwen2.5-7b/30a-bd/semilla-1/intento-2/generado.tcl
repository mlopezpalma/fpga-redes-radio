set_param general.maxThreads 4

open_project -create KV260_Project

create_bd_design "Kria_KV260_Design"

# PS Zynq UltraPS E
set_ps_zynq_ultra_ps_e [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0]
set_property preset {KV260 SOM} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.ACLKEN_INERTIA 0 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_ADDR_WIDTH 32 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PL_clk0_freq 100000000 [get_bd_cells zynq_ultra_ps_e_0]

# Processor System Reset
apply_bd_automation -rule xilinx.com:bd_templ:processor_sys_reset:1.0 -config {Bus_Type {PL} Clk_Source {} Master_Slave_Selection {Master}} [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]

# I2S AXI
set_i2s_axi [create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 i2s_axi_0]
set_property CONFIG.I2S_TYPE {30a} [get_bd_cells i2s_axi_0]
set_property CONFIG.BClk_Type {Output} [get_bd_cells i2s_axi_0]
set_property CONFIG.LRClk_Type {Output} [get_bd_cells i2s_axi_0]
set_property CONFIG.SDOut_Type {Output} [get_bd_cells i2s_axi_0]
set_property CONFIG.SDIn_Type {Input} [get_bd_cells i2s_axi_0]
set_property CONFIG.Data_Width {48 bits (Stereo)} [get_bd_cells i2s_axi_0]

# I2S AXI to PMOD
connect_bd_net [get_bd_pins i2s_axi_0/bclk] [get_bd_pins i2s_axi_0/lrck] [get_bd_pins i2s_axi_0/sd_out] [get_bd_pins i2s_axi_0/sd_in]
set_property -dict [list CONFIG.AXI_DATA_WIDTH {48} CONFIG.AXI_ADDR_WIDTH {16}] [get_bd_intf_pins i2s_axi_0/s_axis_tx]
set_property -dict [list CONFIG.AXI_DATA_WIDTH {48} CONFIG.AXI_ADDR_WIDTH {16}] [get_bd_intf_pins i2s_axi_0/m_axis_rx]

# AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property CONFIG.S_AXIS_TDATA_WIDTH 48 [get_bd_cells axi_dma_0]
set_property CONFIG.M_AXIS_MM2S_TDATA_WIDTH 48 [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins i2s_axi_0/s_axis_tx] [get_bd_intf_pins axi_dma_0/S_AXI_Tx]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# AXI DMA to I2S
set_property -dict [list CONFIG.S_AXIS_S2MM_TDATA_WIDTH 48] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins i2s_axi_0/m_axis_rx] [get_bd_intf_pins axi_dma_0/S_AXI_Rx]

# SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_0
set_property S00_AXI {zynq_ultra_ps_e_0/S_AXI_HP0_FPD} [get_bd_intf_pins sc_0/M00]
set_property S01_AXI {axi_dma_0/S_AXI_CONTROL} [get_bd_intf_pins sc_0/M01]

# Interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net [get_bd_pins i2s_axi_0/irq] [get_bd_pins axi_dma_0/interrupt]
connect_bd_net [get_bd_pins axi_dma_0/s_axis_tvalid_irq] [get_bd_pins axi_dma_0/s_axis_tready_irq]
connect_bd_net [get_bd_pins axi_dma_0/m_axis_tvalid_irq] [get_bd_pins axi_dma_0/m_axis_tready_irq]
connect_bd_intf_net [get_bd_intf_pins xlconcat_0/dout] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Assign addresses
assign_bd_address

# Validate design
validate_bd_design
