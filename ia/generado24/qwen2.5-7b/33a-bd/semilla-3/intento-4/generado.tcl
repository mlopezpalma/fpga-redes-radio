set_param general.maxThreads 4

# Crear un nuevo proyecto si no está abierto
if {[catch {get_property PROJECT_NAME [current_project]}]} {
    create_project kv260_design ./kv260_design -part xck26-sfvc784-2LV-c
}

create_bd_design "kv260_design"

# Create Zynq PS with preset and clocks (using version 3.5)
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
set_property preset_type {KV260} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xil_default_adapter -config {addr_width 32 address_block_start 0x40000000 address_block_end 0x7fffffff} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
create_bd_pin -dir O -type clk pl_clk0
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports pl_clk0]

# Create AXI SmartConnect and Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_intercon_0
apply_bd_automation -rule xil_default_adapter -config {addr_width 32 address_block_start 0x40000000 address_block_end 0x7fffffff} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
create_bd_pin -dir O -type rst pl_reset0
apply_bd_automation -rule xil_default_adapter -config {bus_master_code_gen_interface S_AXI bus.slave 1 has_sreset 0 needs_xرح_0

# Create Sobel IP and map it to M_AXI_HPM0_FPD
set sobel_ip_repo [lindex $argv 0]
create_bd_cell -type ip -vlnv [split $sobel_ip_repo ":" end] sobel_axi_0
apply_bd_automation -rule xil_default_adapter -config {addr_width 32 address_block_start 0x40000000 address_block_end 0x7fffffff} [get_bd_intf_pins sobel_axi_0/S_AXI]

# Create AXI DMA and connect it to Sobel IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.c_sg {0}] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins sobel_axi_0/S_AXIS_X]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins sobel_axi_0/M_AXIS_Y]
create_bd_pin -dir O -type clk s_axis_x_clk
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports s_axis_x_clk]
create_bd_pin -dir O -type rst s_axis_x_rst
apply_bd_automation -rule xil_default_adapter -config {bus_master_code_gen_interface S_AXI bus.slave 1 has_sreset 0 needs_xرح_0

# Connect DMA to SmartConnect and map registers
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_HP0] [get_bd_intf_pins axi_intercon_0/M Masters]
apply_bd_automation -rule xil_default_adapter -config {addr_width 32 address_block_start 0x40000000 address_block_end 0x7fffffff} [get_bd_intf_pins axi_dma_0/S_AXI_HP0]

# Connect DMA interrupts to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/pl_ps_irq0] [get_bd_intf_pins xlconcat_0/In0]
apply_bd_automation -rule xil_default_adapter -config {bus_master_code_gen_interface S_AXI bus.slave 1 has_sreset 0 needs_xرح_0

# Connect clocks and resets
connect_bd_net [get_bd_pins pl_clk0] [get_bd_pins axi_dma_0/pl_clk0]
connect_bd_net [get_bd_pins pl_reset0] [get_bd_pins axi_dma_0/pl_reset0]

assign_bd_address -address_block_start 0x40000000 -address_block_end 0x7fffffff -mem_base 0x40000000 -offset 0x0 [get_bd_addr_segs {axi_intercon_0/Master/Reg }]
validate_bd_design
