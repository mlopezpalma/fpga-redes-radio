set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

create_bd_design kv260

# Apply Zynq UltraPS E preset with specific parameters
apply_preset zynq_ultra_ps_e -param {
    M_AXI_HPM0_FPD_width 32
    M_AXI_HPM0_FPD_addr_width 17
    pl_clk0_freq 100000000
    pl_ps_irq0 true
}

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:SmartConnect:2.1 SmartConnect_0
create_bd_cell -type ip -vlnv libro-fpga:libro:arbitro_axi:1.0 arbitro_0

connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins SmartConnect_0/aclk]
connect_bd_net [get_bd_pins proc_sys_reset_0/slowest_sync_clk] [get_bd_pins SmartConnect_0/pl_clk0]

# Apply BD automation for SmartConnect
apply_bd_automation -rule xilinx.com:bd_templating:smartconnect:1.0 -config {make_external "No" auto_address_group "false" address_group "" } -dir DataFlow -mode Single -instance SmartConnect_0

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
set_property -dict [list CONFIG.C_GPIO_WIDTH {2} CONFIG.C_BASEADDR {0x40000000} CONFIG.C_ALL_OUTPUTS {1}] [get_bd_cells axi_gpio_0]
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/S_AXI] -destination [get_bd_pins SmartConnect_0/aximm_fpd_0_awtarget]
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/gpio2_io_o] -destination [get_bd_pins arbitro_0/gnt_in_1]
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/gpio2_io_i] -destination [get_bd_pins arbitro_0/req_out_1]

# Apply BD automation for address block
apply_bd_automation -rule xilinx.com:bd_templating:address_block:1.0 -config {addr_width 32} -dir DataFlow -mode Single -instance SmartConnect_0

assign_bd_address
validate_bd_design
save_project
