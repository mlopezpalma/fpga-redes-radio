set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project kv260 ${out_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create a block design
create_bd_design kv260

# Create Zynq Ultra PS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION STRING "xps" CONFIG.PCW_PRESET_DEFAULT {Preset Selection|ZynQ UltraScale+ MP SoC} CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.CLK0_PERIPHERAL_FREQMHZ 100] [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_CLK_HZ 100000000 [get_bd_cells zynq_ultra_ps_e_0]

# Create Proc Sys Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps7_reset

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_0
set_property -dict [list CONFIG.NUM_SI 1] [get_bd_cells sc_0]
apply_bd_automation -rule xil_default_uni_port -config {port_name {mac_0} port_type {aximm}} [get_bd_intf_pins mac_0]

# Add IP: libro-fpga:libro:mac_axi:1.0
create_ip -name mac_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name mac_0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_ips mac_0]
apply_bd_automation -rule xil_default_uni -config {s_axi_interface {aximm}} [get_bd_intf_pins sc_0/S00_AXI]

# Add IP: axi_dma
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {32} CONFIG.M_AXIS_DATA_WIDTH {64}] [get_ips axi_dma_0]
apply_bd_automation -rule xil_default_uni -config {s_axis_interface {axis} m_axis_interface {axis}} [get_bd_intf_pins axi_dma_0/S_AXIS_AB]
set_property -dict [list CONFIG.TUSER_WIDTH {0}] [get_bd_intf_pins axi_dma_0/S_AXIS_AB]

# Add IP: axis_subset_converter
create_ip -name axis_subset_converter_v2_0 -version 1.1 -vendor xilinx.com -library ip -module_name axis_subset_converter_0
set_property -dict [list CONFIG.S_TDATA_NUM_BYTES.VALUE_SRC USER CONFIG.S_TDATA_NUM_BYTES {5} CONFIG.M_TDATA_NUM_BYTES {8}] [get_ips axis_subset_converter_0]

# Connect DMA to SmartConnect
connect_bd_intf_net [get_bd_intf_pins sc_0/S00_AXI] [get_bd_intf_pins axi_dma_0/M_AXIS_A2S]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins axis_subset_converter_0/S_TDATA]
set_property -dict [list CONFIG.SC_TYPE {SC_SINGLE} CONFIG.SC_NUM_SI {1}] [get_bd_cells sc_0]

# Connect PS interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_irqs
add_bd_intf_pins xl_concat_irqs S00_AXI
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins xl_concat_irqs/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins ps7_reset/sys_rst] [get_bd_intf_pins axi_dma_0/s_axi_aresetn]

# Assign addresses and validate design
assign_bd_address -offset 0x40000000 -range 64MB -mode Discrete [get_bd_addr_segs {axi_dma_0/M_AXI_S2MM }]
validate_bd_design

save_bd_design
