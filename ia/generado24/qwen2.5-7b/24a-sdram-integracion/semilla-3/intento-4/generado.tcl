set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c

# Create Zynq UltraPS E core and apply board preset
create_ip -name zynq_ultra_ps_e -version 3.5 -vendor xilinx.com -library ip -module_name ps7_0
apply_board_preset [get_files [make_file_path [file normalize [get_files -all -filter {board_preset*}]]]]

# Create AXI SmartConnect IP and connect to SDRAM IP
create_ip -name axi_interconnect -version 2.1 -vendor xilinx.com -library ip -module_name sc0_0
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.NUM_SI {1}] [get_ips sc0_0]

# Create SDRAM AXI IP and connect to Zynq UltraPS E core
create_ip -name libro_fpga_libro_sdram_axi -version 1.0 -vendor ip_dir -library ip -module_name sdram_0
set_property -dict [list CONFIG.ACLK {pl_clk0}] [get_ips sdram_0]
set_property -dict [list CONFIG.S_AXI {ps7_0/M_AXI_HPM0_FPD}] [get_ips sc0_0]

# Connect SDRAM AXI to SmartConnect IP
connect_bd_intf_net [get_bd_intf_pins ps7_0/HBM0_ACE] [get_bd_intf_pins sc0_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins sdram_0/s_axi] [get_bd_intf_pins sc0_0/M00_AXI]

# Create external ports for SDIO and SDRAM
create_bd_port -dir O -from 7 -to 0 sd_dq_o
create_bd_port -dir I -from 31 -to 0 sd_dq_i
create_bd_port -dir O sd_dq_oe

# Connect SDRAM AXI to external ports
connect_bd_intf_net [get_bd_intf_pins sc0_0/M00_AXI] [get_bd_intf_net_pins sdram_0/m_axi]

# Create external interface for pet and lec signals
create_bd_port -dir O -width 64 s_axis_pet
create_bd_port -dir I -width 32 m_axis_lec

# Connect SDRAM AXI to external interface
connect_bd_intf_net [get_bd_intf_pins sc0_0/M00_AXI] [get_bd_intf_net_pins pet_0/s_axis]
connect_bd_intf_net [get_bd_intf_net_pins lec_0/m_axis] [get_bd_intf_pins sc0_0/S00_AXI]

# Create and connect pet_0 and lec_0
create_ip -name axi_stream_v2_1 -vendor xilinx.com -library ip -module_name pet_0
create_ip -name axi_stream_v2_1 -vendor xilinx.com -library ip -module_name lec_0

# Connect pet_0 to SDRAM AXI
connect_bd_intf_net [get_bd_intf_pins sc0_0/S00_AXI] [get_bd_intf_net_pins pet_0/m_axis]

# Connect lec_0 to SmartConnect IP
connect_bd_intf_net [get_bd_intf_pins sc0_0/M00_AXI] [get_bd_intf_net_pins lec_0/s_axis]

# Connect processor system reset and interrupt
create_bd_pin -dir O pl_ps_irq0
set_property CONFIG.ACLK [get_bd_pins ps7_0/pl_clk0] [get_bd_pins sdram_0/aclk]
set_property CONFIG.ARESETN [get_bd_pins ps7_0/ps_resetn] [get_bd_pins sdram_0/aresetn]

# Validate the design
assign_bd_address
validate_bd_design

# Save and close project
save_project
close_project
