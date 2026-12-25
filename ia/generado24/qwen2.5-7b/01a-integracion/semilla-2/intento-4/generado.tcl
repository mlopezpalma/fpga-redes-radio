set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project kv260 ${out_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
add_files -norecurse $repo_ip

create_bd_design kv260

# Create Zynq UltraPS E (using version 3.5 as it is the latest supported for this part)
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
set_property preset "KV260" [get_bd_cells zynq_ultra_ps_e_0]

# Set M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE property correctly
set_property CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE 32 [get_bd_pins {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_AWADDR}]

# Set PSU_PLCLK0_FREQ property
set_property CONFIG.PSU_PLCLK0_FREQ.VALUE_SRC USER [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_PLCLK0_FREQ.VALUE 100 [get_bd_pins {zynq_ultra_ps_e_0/pl_clk0}]

# Set PSU_EMIO_PPS_PERIPHERAL.ARESETN_NAME and PSU_EMIO_PPS_PERIPHERAL.ARESETN_SRC properties
set_property CONFIG.PSU_EMIO_PPS_PERIPHERAL.ARESETN_NAME peripheral_aresetn [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_EMIO_PPS_PERIPHERAL.ARESETN_SRC PERIPHERAL [get_bd_cells zynq_ultra_ps_e_0]

# Create proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 smartconnect_0
set_property CONFIG.S_AXI_BASEADDR.VALUE 0x40000000 [get_bd_cells smartconnect_0]
set_property CONFIG.S_AXI_HIGHADDR.VALUE 0x400FFFFF [get_bd_cells smartconnect_0]

# Add LED Respire IP and connect it
create_bd_cell -type ip -vlnv libro-fpga:libro:led_respira_axi:1.0 led_respira_0
set_property CONFIG.S_AXI_BASEADDR.VALUE 0x40002000 [get_bd_cells led_respira_0]
set_property CONFIG.S_AXI_HIGHADDR.VALUE 0x40003FFF [get_bd_cells led_respira_0]

# Connect S_AXI_ACLK and S_AXI_ARESETN
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins led_respira_0/s_axi_aclk]
set_property S_AXI_ARESETN [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_intf_pins led_respira_0/s_axi_arst]

# Make external ports
make_bd_pins_external [get_bd_pins {led_respira_0/led_parpadeo led_respira_0/led_respira}]

# Assign addresses and validate design
assign_bd_address -offset 0x40002000 -range 0x1000 -offset_axis 0 -address_block [get_bd_addr_segs {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD }]
validate_bd_design

# Save the design
save_bd_design
