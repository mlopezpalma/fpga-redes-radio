set_param general.maxThreads 4
create_project kv260_design kv260_design -part xck26-sfvc784-2LV-c
update_ip_catalog -rebuild

# Open block design
open_bd_design [current_bd_file]

# Create PS ZYNQ UltraScale+
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property preset {KV260 SOM} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {has_debug false has_m_AXI_LITE false has_timer true } [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_freq 100000000 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property name SC [get_bd_cells axi_interconnect_0]
apply_bd_automation -rule xilinx.com:bd_rule:clusterr -config {name SC type interconnect } [get_bd_cells axi_interconnect_0]

# Create FIR IP
create_ip -name fir_axi -version 1.0 -vendor libro-fpga.com -library livro -module_name fir_axi_0
set_property ip_repo_paths [lindex $argv 0] [current_project]
update_ip_catalog

# Connect IP to SmartConnect
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI_HP0]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list C_CHANNEL_WIDTH {16} C_FIFO_TYPE_S2MM {None} C_S2MM_USE_HIPRIORITY {0}] [get_bd_cells axi_dma_0]
apply_bd_automation -rule xilinx.com:bd_rule:axis -config {s_include_axis_tdata 1 s_include_axis_tkeep 0 s_include_axis_tlast 1 s_include_axis_tuser 0 s_include_axis_tvalid 1 s_include_axis_tready 1} [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
apply_bd_automation -rule xilinx.com:bd_rule:axis -config {s_include_axis_tdata 1 s_include_axis_tkeep 0 s_include_axis_tlast 1 s_include_axis_tuser 0 s_include_axis_tvalid 1 s_include_axis_tready 1} [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
apply_bd_automation -rule xilinx.com:bd_rule:address_periph -config {addr_width 32 } [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
apply_bd_automation -rule xilinx.com:bd_rule:address_periph -config {addr_width 32 } [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Connect DMA to SmartConnect
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0] [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_AXI] [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M02_AXI] [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Connect DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_bd_intf_port -name mm2s_introut -type M_AXI [get_bd_cells xlconcat_0]
add_bd_intf_port -name s2mm_introut -type M_AXI [get_bd_cells xlconcat_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/mm2s_introut] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s2mm_introut] [get_bd_intf_pins xlconcat_0/In1]
connect_bd_intf_net [get_bd_intf_pins xlconcat_0/out_0] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Connect PS reset to IP
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property name rst [get_bd_cells proc_sys_reset_0]
apply_bd_automation -rule xilinx.com:bd_rule:address_periph -config {addr_width 32 } [get_bd_intf_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins proc_sys_reset_0/slowest_sync_rst]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins fir_axi_0/arstn]

# Assign addresses
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode slave [get_bd_addr_segs {axi_interconnect_0/S00_AXI_HP0/FPD_ADDR] [get_bd_addr_segs {fir_axi_0/M_AXI}]
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode slave [get_bd_addr_segs {axi_interconnect_0/S00_AXI_HP0/FPD_ADDR] [get_bd_addr_segs {axi_dma_0/M_AXI_MM2S}]
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode slave [get_bd_addr_segs {axi_interconnect_0/S00_AXI_HP0/FPD_ADDR] [get_bd_addr_segs {axi_dma_0/M_AXI_S2MM}]

# Validate design
validate_bd_design
