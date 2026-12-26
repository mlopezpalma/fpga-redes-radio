set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog -rebuild
create_bd_design kv260

# Zynq Ultra PS E
apply_bd_automation -rule xilinx_zu_zynquplus_ultra_ps_e_from_ps -config {make_external 1 master_apm "Auto" master_clk_src "PL Clock" master_sys_clk_freq "100.000 MHz"} [get_bd_cells zynq_ultra_ps_e]
set_property preset "KV260 SOM" [get_bd_cells zynq_ultra_ps_e]

# Proc Sys Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 SmartConnect_0
set_property M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_cells SmartConnect_0]
apply_bd_automation -rule xilinx_zu_zynquplus_smartconnect_single -config {make_external 1 fixed_location "C:/IP/led_respira_0" master_apm "Auto"} [get_bd_cells SmartConnect_0]

# Connect led_respira_0 to M_AXI_HPM0_FPD
create_bd_cell -type ip -vlnv libro-fpga:libro:led_respira_axi:1.0 led_respira_0
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e:psu_aclk] [get_bd_pins led_respira_0/s_axi_aclk]
set_property S_AXI_ARESETN [get_bd_pins zynq_ultra_ps_e:psu_reset_sys] [get_bd_pins led_respira_0/aresetn]
apply_bd_automation -rule xilinx_zu_zynquplus_mig_interconnect_single -config {Master "MIG_0" Slave "SmartConnect_0"} [get_bd_intf_pins led_respira_0/s_axi]

# Make external pins
make_bd_pins_external [get_bd_pins {led_parpadeo led_respira}]

# Assign addresses
assign_bd_address -address_block 0x43000000 -offset 0x00000000 [get_bd_addr_segs zynq_ultra_ps_e/psu_axi_periph/M_AXI_PSO/Reg]

validate_bd_design

save_bd_design
