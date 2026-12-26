set_param general.maxThreads 4
create_project kv260_sobel axi_kria/kv260_sobel -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create PS Zynq UltraScale+
create_bd_cell -type ip -vlnv xilip:xilinx_zynquplus:1.0 zynq_ultra_ps_e_0
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {m00_mem_base_address_auto_private m00_periph_base_address_auto_private m00_interrupt_onboard} [get_bd_cells zynq_ultra_ps_e_0]
set_property preset "KV260 SOM" [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_intercon_0
set_property name {sc_main} [get_bd_cells axi_intercon_0]
set_property S00_AXI{base_addr} [get_property CONFIG.P_S00_AXI_BASEADDR [get_bd_cells zynq_ultra_ps_e_0]] [get_bd_intf_pins axi_intercon_0/S00_AXI]
set_property S00_AXI{addr_width} 32 [get_bd_intf_pins axi_intercon_0/S00_AXI]

# Create Sobel IP
create_bd_cell -type ip -vlnv libro-fpga:libro:sobel_axi:1.0 sobel_ip_0
set_property CONFIG.AXI4LITE_BASE_ADDR [get_property CONFIG.P_S00_AXI_BASEADDR [get_bd_cells zynq_ultra_ps_e_0]] [get_bd_intf_pins sobel_ip_0/S_AXILiteS]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property SC{base_addr} [get_property CONFIG.P_S00_AXI_BASEADDR [get_bd_cells zynq_ultra_ps_e_0]] [get_bd_intf_pins axi_dma_0/SC]
set_property MM2S_DATA_WIDTH 8 [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
set_property S2MM_DATA_WIDTH 8 [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
create_bd_port -dir I -from 7 -to 0 img_in
create_bd_port -dir O -from 7 -to 0 img_out
connect_bd_net [get_bd_ports img_in] [get_bd_pins axi_dma_0/M_AXIS_MM2S]
connect_bd_net [get_bd_pins axi_dma_0/S_AXIS_S2MM] [get_bd_ports img_out]

# Connect DMA to SmartConnect and IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_intercon_sc_0
set_property name {sc_dma} [get_bd_cells axi_intercon_sc_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_intercon_sc_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_intercon_sc_0/S01_AXI] [get_bd_intf_pins sobel_ip_0/S_AXILiteS]

# Connect IP and DMA to HPM0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_intercon_hpm_0
set_property name {sc_hpm} [get_bd_cells axi_intercon_hpm_0]
connect_bd_intf_net [get_bd_pins axi_intercon_sc_0/M00_AXI] [get_bd_intf_pins axi_intercon_hpm_0/S00_AXI]
connect_bd_intf_net [get_bd_pins axi_intercon_hpm_0/M01_AXI] [get_bd_intf_pins sobel_ip_0/M_AXI]

# Connect DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_irq_0
connect_bd_net [get_bd_pins axi_dma_0/pl_ps_irq0] [get_bd_pins xlconcat_irq_0/In0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins xlconcat_irq_0/In1]

# Connect clock and reset
set_property clock {pl_clk0} [get_bd_pins axi_dma_0/S_AXI_ACLK]
set_property reset {pl_reset_out_n} [get_bd_intf_pins axi_dma_0/S_AXI_ARESETN]

assign_bd_address -offset 0x40000000 -range 256MB [get_bd_addr_segs {sc_hpm/HP0_FPD/MEMORY_MAP }]
validate_bd_design
