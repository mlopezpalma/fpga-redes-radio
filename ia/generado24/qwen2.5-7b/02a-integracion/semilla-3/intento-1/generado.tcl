set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
add_files ${ip_repo}/libro-fpga/libro/mac_axi/1.0 -norecurse
update_compile_order -fileset sources_1
create_bd_design kv260

# Create Zynq Ultra PS E and connect it to the board
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PCW_USE_M_AXI_HPM0_FPD {1} CONFIG.PCW_M_AXI_HPM0_FPD_DATA_WIDTH {32} CONFIG.PCW_PL003_I2C奴隶{DISABLED} CONFIG.PCW_PL服务平台 {PL_ONLY}] [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_PL000_Clk0源 {100_MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_USE_S_AXI_HP0 {1} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA2_PERiph_RAMDISP {DKVR} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA2_PERiph_CLKEN {TRUE} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA1_PERiph_CLKEN {FALSE} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA1_PERiph_RAMDISP {DKVR} [get_bd_cells zynq_ultra_ps_e_0]

# Create proc_sys_reset and SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset ps7_sc_rst_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0

# Connect mac_axi to M_AXI_HPM0_FPD and apply automation
set mac_0 [get_bd_cells mac_0]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {s_address_width 32 m_address_width 32} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Create axi_dma and connect it to S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.S_AXIS_MM2S_TDATA_NUM_BYTES {4}] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_dma_0/S_AXI_HP0]

# Create axis_subset_converter and connect it to S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter axis_subset_converter_0
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axis_subset_converter_0/S_AXIS]
set_property -dict [list CONFIG.TDATA_NUM_BYTES {4}] [get_bd_cells axis_subset_converter_0]

# Create xlconcat and connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xl_concat_0
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM_TDATA] [get_bd_intf_pins axis_subset_converter_0/M_AXIS]
set_property -dict [list CONFIG.NUM_PORTS {4}] [get_bd_cells xl_concat_0]

# Connect interrupts to pl_ps_irq0
connect_bd_net [get_bd_nets ps7_sc_rst_0/peripheral_aresetn] [get_bd_pins axi_dma_0/s_axi_control/aresetn]
connect_bd_net [get_bd_nets sc_0/sc_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_nets sc_0/sc_aresetn] [get_bd_pins ps7_sc_rst_0/peripheral_reset]

# Validate and save the design
validate_bd_design
save_bd_design
