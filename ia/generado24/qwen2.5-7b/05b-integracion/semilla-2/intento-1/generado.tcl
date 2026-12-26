set_param general.maxThreads 4
set repo_path [lindex $argv 0]
set output_path [lindex $argv 1]

create_project kv260 ${output_path}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog -refresh

create_bd_design kv260

# Add Zynq Ultra PS E
add_instance zynq_ultra_ps_e 0 -parameter CONFIG_VCK190_PART "xilinx.com:vck190:part:1.3"
set_property CONFIG.PSU_VERSION "V2_5" [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.ASCLKN "100.000" [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.M_AXI_HPM0_FPD_DATA_WIDTH "32" [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.PSU_PL_BASIC_CONTROL {Enable PL IP in PS} [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.PSU_EMIO_PERIPHERAL_ARESETN {1} [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.PSU_GCR_PLPSIRQ {1} [get_bd_cells zynq_ultra_ps_e]

# Add proc_sys_reset
create_ip -name proc_sys_reset -version 5.0 -vendor xilinx.com -library ip -module_name reset_0

# Add SmartConnect
create_ip -name smartconnect -version 2.0 -vendor xilinx.com -library ip -module_name sc_0
set_property CONFIG.ASSIGN_IP {SC_SINGLE} [get_bd_cells sc_0]
set_property CONFIG.SC_NUM_MASTER 1 [get_bd_cells sc_0]

# Add FIFO Synchronous AXI
create_ip -name fifo_generator -version 13.2 -vendor xilinx.com -library ip -module_name fifo_sinc_0
set_property CONFIG.DATA_WIDTH 32 [get_ips fifo_sinc_0]
set_property CONFIG.READ_DEPTH 512 [get_ips fifo_sinc_0]
set_property CONFIG.USE_SYNCHRONOUS_CLK true [get_ips fifo_sinc_0]
set_property CONFIG.ACLK_RELATIONSHIP {Asterisk} [get_ips fifo_sinc_0]
set_property CONFIG.S_ACLK Relationship A [get_bd_pins zynq_ultra_ps_e/PL clock 0]
set_property CONFIG.M_AXIS_DATA_WIDTH 32 [get_ips fifo_sinc_0]
set_property CONFIG.S_AXIS_DATA_WIDTH 32 [get_ips fifo_sinc_0]

# Connect FIFO Synchronous AXI
connect_bd_net [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_pins fifo_sinc_0/S_ACLK]
connect_bd_net [get_bd_pins reset_0/peripheral_aresetn] [get_bd_pins fifo_sinc_0/s_axis_aresetn]

# Add axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_0
set_property CONFIG.TDATA_NUM_BYTES 4 [get_bd_cells axis_data_fifo_0]
set_property CONFIG.C_DEPTH 16 [get_bd_cells axis_data_fifo_0]

# Connect axis_data_fifo
connect_bd_intf_net -intf_net s_axis_x [get_bd_pins axis_data_fifo_0/M_AXIS] [get_bd_pins fifo_sinc_0/m_axis]
connect_bd_intf_net -intf_net m_axis_y [get_bd_pins axis_data_fifo_0/S_AXIS] [get_bd_pins sc_0/SC_IN]

# Apply BD Automation
apply_bd_automation -rule xilinx.com:bd_templ:smartconnect:1.0 -config {make_external "No" create_new_interface "Yes" master_intf_type "AXI4" slave_intf_type "AXI4" } [get_bd_cells sc_0]
set_property CONFIG.SC_NUM_MASTER 1 [get_bd_cells sc_0]

# Assign addresses and validate design
assign_bd_address
validate_bd_design

save_project -force
