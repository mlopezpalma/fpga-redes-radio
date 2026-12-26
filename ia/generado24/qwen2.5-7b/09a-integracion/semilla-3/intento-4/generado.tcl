set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

create_bd_design kv260

# Create and configure Zynq UltraPS E instance
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PCW_M_AXI_HPM0_FPD_DATA_WIDTH {32} CONFIG.PCW_M_AXI_HPM0_FPD_ADDR_WIDTH {17} CONFIG.PCW_PL_WR_PRELOAD {Disable} CONFIG.PCW_PL🥇WR_PRELOADiffany.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create and configure proc_sys_reset instance
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Create and configure SmartConnect instance
create_bd_cell -type ip -vlnv xilinx.com:ip:SmartConnect:2.1 SmartConnect_0
set_property -dict [list CONFIG.SOC_MAX_MEM {3} CONFIG.NUM_MI {1}] [get_bd_cells SmartConnect_0]

# Connect clocks and resets
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins zynq_ultra_ps_e_0/pl_rst_out]
connect_bd_net [get_bd_pins proc_sys_reset_0/slowest_sync_clk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

# Create and configure arbitro_axi instance
create_bd_cell -type ip -vlnv libro-fpga:libro:arbitro_axi:1.0 arb_0

# Connect clocks to arbitro_axi instance
connect_bd_net [get_bd_pins proc_sys_reset_0/slowest_sync_clk] [get_bd_pins arb_0/aclk]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins arb_0/aresetn]

# Create and configure axi_gpio instance
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0

# Set properties for axi_gpio instance
set_property -dict [list CONFIG.C_GPIO_WIDTH {4} CONFIG.C_BASEADDR {0x40000000} CONFIG.C_ALL_OUTPUTS {1}] [get_bd_cells axi_gpio_0]

# Connect axi_gpio to SmartConnect
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/S_AXI] -destination [get_bd_pins SmartConnect_0/aximm_fpd_0_awtarget]
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/gpio_io_o(1)] -destination [get_bd_pins arb_0/gnt_in_1]
create_bd_pin_connect -source [get_bd_pins axi_gpio_0/gpio_io_i(1)] -destination [get_bd_pins arb_0/req_out_1]

# Validate and save the design
assign_bd_address
validate_bd_design
save_project
