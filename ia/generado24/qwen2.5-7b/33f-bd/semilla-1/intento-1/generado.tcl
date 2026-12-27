set_param general.maxThreads 4

# Load IP repository
set ip_repo [lindex $argv 0]
set_property ip_repo_paths $ip_repo [current_fileset]
update_ip_catalog

# Create design for KV260 (XCK26-SFVC784-2LV-C)
create_bd_design "kv260_design"

# Add PS Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property preset {xilinx.com:kria:kv260_som:1.4} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.ACLKEN_HPM 1 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_PL011_UART_PERIPHERAL {disabled} [get_bd_cells zynq_ultra_ps_e_0]

# Add AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property CONFIG.NUM_SI 3 [get_bd_cells axi_interconnect_0]
set_property CONFIG.NUM_MI 1 [get_bd_cells axi_interconnect_0]

# Add AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_S2MM_TDATA_WIDTH {8} CONFIG.M_AXIS_MM2S_TDATA_WIDTH {8}] [get_bd_cells axi_dma_0]
set_property CONFIG.FPGA_INTERCONNECT true [get_bd_cells axi_dma_0]

# Connect DMA to SmartConnect
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_interconnect_0/M01_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins axi_interconnect_0/S01_AXI]

# Add Morphology IP instances
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 erosion_ip_0
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 dilation_ip_0

# Connect Erosion IP to DMA S2MM and M2S
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins erosion_ip_0/S_AXIS_X]
connect_bd_intf_net [get_bd_intf_pins erosion_ip_0/M_AXIS_Y] [get_bd_intf_pins dilation_ip_0/S_AXIS_X]

# Connect Dilation IP to DMA S2MM and M2S
connect_bd_intf_net [get_bd_intf_pins dilation_ip_0/M_AXIS_Y] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# Add SmartConnect for PS AXI HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_hp0
set_property CONFIG.NUM_SI 2 [get_bd_cells axi_interconnect_hp0]
set_property CONFIG.NUM_MI 1 [get_bd_cells axi_interconnect_hp0]

# Connect DMA to PS AXI HP0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_HP0] [get_bd_intf_pins axi_interconnect_hp0/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_hp0/S00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0]

# Add Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property CONFIG.C_AUX_RESET_HIGH {false} [get_bd_cells proc_sys_reset_0]
set_property CONFIG.C_EXT_RST_WIDTH 128 [get_bd_cells proc_sys_reset_0]

# Connect PS Reset to DMA and IP instances
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_0/pl_clk0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins erosion_ip_0/aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins dilation_ip_0/aresetn]

# Connect DMA interrupts to PS IRQ
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_irq
set_property CONFIG.NUM_PORTS 4 [get_bd_cells xlconcat_irq]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axi_injecterr] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axi_timeout] [get_bd_intf_pins xlconcat_irq/In0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axis_mm2s_tlast] [get_bd_intf_pins xlconcat_irq/In1]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s_axis_s2mm_tready] [get_bd_intf_pins xlconcat_irq/In2]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axis_s2mm_tlast] [get_bd_intf_pins xlconcat_irq/In3]

# Connect DMA AXI and IP registers to HPM
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_dma_0/m_axi_mm2s]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins erosion_ip_0/s_axi]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins dilation_ip_0/s_axi]

# Validate design
assign_bd_address
validate_bd_design -force
