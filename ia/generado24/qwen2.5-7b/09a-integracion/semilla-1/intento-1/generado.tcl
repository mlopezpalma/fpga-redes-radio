set_param general.maxThreads 4

set ip_repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog -refresh_cache

create_bd_design kv260

# Zynq Ultra PS E
apply_preset zynq_ultra_ps_e -name "ZYNQ_ULTRA_PSE" -params {{"M_AXI_HPM0_FPD_ADDR_WIDTH" 32} {"PL_PS_CLK_FREQ_HZ" 100000000} {"PL_PS_RESET_ENABLE" true}}
set_property CONFIG.ACLK_SRC pl_clk0 [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE_SRC USER [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD_AWADDR]

# Proc Sys Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_0
set_property CONFIG.NUM_SI 1 [get_bd_cells sc_0]
set_property CONFIG.SI_DATA_WIDTH.VALUE_SRC USER [get_bd_pins sc_0/SI_DATA]
set_property CONFIG.SI_ADDR_WIDTH.VALUE_SRC USER [get_bd_pins sc_0/SI_ADDR]

# Arbitro AXI
create_ip -name arbiter -version 1.0 -vendor libro-fpga.libro.vivado-ip -library IP -module_name arbitro_0
set_property CONFIG.ACLK_SRC pl_clk0 [get_bd_cells arbitro_0]
set_property CONFIG.ARESETN_SRC peripheral_aresetn [get_bd_cells arbitro_0]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {s_axi {M_AXI_HPM0_FPD}} [get_bd_intf_pins arbitro_0/S_AXI]

# GPIO
create_ip -name axi_gpio -version 2.0 -vendor xilinx.com -library ip -module_name gpio_0
set_property CONFIG.C_GPIO_WIDTH 4 [get_bd_cells gpio_0]
set_property CONFIG.C_ALL_INPUTS 1 [get_bd_cells gpio_0]
set_property CONFIG.C_ALL_OUTPUTS 0 [get_bd_cells gpio_0]
connect_bd_net [get_bd_pins arbitro_0/req] [get_bd_pins gpio_0/S_AXI_ARVALID]
connect_bd_net [get_bd_pins gpio_0/S_AXI_AWREADY] [get_bd_pins arbitro_0/GNT]
assign_bd_address [get_bd_addr_segs {sc_0/Data/RegSlice_Out/Intellisignal/Write Address Channel/AXI4GenericMem cbd2365d-79f8-431a-bc4b-c25e6d000000}]

# Validate BD Design
validate_bd_design

# Save the design
save [current_bd_file]
