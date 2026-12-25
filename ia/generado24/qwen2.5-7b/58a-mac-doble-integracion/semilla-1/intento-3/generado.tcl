set_param general.maxThreads 4

# Assuming you have an existing Vivado project, if not, you need to create one first.
open_project -force my_project

create_ip_run [get_files -of_objects [get_ips zynq_ultra_ps_e_0] -filter {FILE_TYPE == "xsa"}]

# Zynq UltraPS E with board preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0

set_property CONFIG.PSU_VERSION "KV260" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_Platform "xilinx.com:kria:kv260_som:1.4" [get_bd_cells zynq_ultra_ps_e_0]

# Set M_AXI_HPM0_FPD to 32 bits
set_property CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH {32} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# PL clock at 100 MHz and PS IRQ0
create_bd_pin -dir O -type clk pl_clk0
set_property CONFIG.C_CLK_FREQ {100000000} [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
create_bd_pin -dir O -type rst pl_reset0
create_bd_pin -dir O -type interrupt pl_ps_irq0

# Proc_sys_reset for PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# SmartConnect between PS and AXI4-Lite slaves
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 smart_connect_0

set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins smart_connect_0/S00_AXILihn]
set_property S_AXI_ARESETN [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_intf_pins smart_connect_0/S00_AXILihn]

# IP: libro-fpga:libro:mac_doble_axi:1.0
create_ip -name mac_doble_axi -version 1.0 -vendor livro.com -library livro -module_name mac_doble_axi_0

set_property S_AXIS_TRIIihn [get_bd_intf_pins smart_connect_0/M00_AXILihn] [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]
set_property M_AXIS_Yihn [get_bd_intf_pins smart_connect_0/S01_AXILihn] [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y]

# AXI DMA without Scatter Gather
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0

set_property M_AXI_MM2S_ADDR_WIDTH {32} [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
set_property S_AXIS_MM2S_TDATA_NUM_BYTES {4} [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]

# MM2S: AXI DMA to s_axis_trio
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_mm2s

set_property S_AXIS_TDATA_WIDTH {24} [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]
set_property M_AXIS_TDATA_WIDTH {32} [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]

connect_bd_intf_net -intfnet [get_bd_intf_nets s_axis_trio_to_mm2s_converter] -source [get_bd_intf_pins axis_subset_converter_mm2s/M_AXIS] -destination [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]

# S2MM: m_axis_y to AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_s2mm

set_property S_AXIS_TDATA_WIDTH {16} [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y]
set_property M_AXIS_TDATA_WIDTH {32} [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

connect_bd_intf_net -intfnet [get_bd_intf_nets s2mm_converter_to_dma] -source [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y] -destination [get_bd_intf_pins axis_subset_converter_s2mm/M_AXIS]

# Connect M_AXI_MM2S and M_AXI_S2MM to S_AXI_HP0_FPD
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Interrupts to pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

add_interconnect -from [get_bd_pins mac_doble_axi_0/interrupt] -to [get_bd_pins axi_dma_0/interrupt]

set_property C_NUM_PORTS {2} [get_bd_cells xlconcat_0]
set_property C_IN_WIDTH {1} [get_bd_cells xlconcat_0]
connect_bd_intf_net -intfnet [get_bd_intf_nets interrupt_to_xlconcat] -source [get_bd_pins axi_dma_0/interrupt] -destination [get_bd_pins xlconcat_0/In0]

set_property S_AXIS_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins xlconcat_0/dout]
connect_bd_net -net interrupt_to_pl_ps_irq0 [get_bd_pins xlconcat_0/dout] [get_bd_pin pl_ps_irq0]

# Assign BD addresses
assign_bd_address

# Validate BD design with IP validation
validate_bd_design

# Run ip_vivado.py to validate the design with packed IPs
exec tools/ip_vivado.py validate_bd_design
