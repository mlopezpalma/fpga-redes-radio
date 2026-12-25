puts "Loading IP Repository and Setting Parameters"
set_param general.maxThreads 4

# Define the path to the IP repository
set ip_dir [file normalize "[file dirname [info script]]/ip_repo"]

# Open a project if not already open
if {[llength [get_projects -quiet]] == 0} {
    create_project kv260_design ./kv260_design -part xck26-sfvc784-2LV-c
}

# Update IP catalog with the new path
set_property ip_repo_paths $ip_dir [current_project]
update_ip_catalog

puts "Creating Design Hierarchy"
create_bd_design "KV260_Design"

puts "Creating Zynq UltraPS E"
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

puts "Configuring M_AXI_HPM0_FPD and pl_clk0"
set_property -dict [list CONFIG.PSU_VERSION {2021.2}] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_port -dir I -type clk pl_clk0
create_bd_port -dir O -type rst processor_sys_reset

puts "Creating AXI SmartConnect"
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_MI 4 CONFIG.NUM_SI 1] [get_bd_cells axi_interconnect_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_0/aclk]
connect_bd_net [get_bd_pins processor_sys_reset/n] [get_bd_pins axi_interconnect_0/aresetn]

puts "Connecting M_AXI_HPM0_FPD to AXI SmartConnect"
create_bd_port -dir O -type axi4 m_axi_hpm0_fpd
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_ports m_axi_hpm0_fpd]

puts "Connecting Memory IP to AXI SmartConnect"
create_bd_cell -type ip -vlnv libro-fpga:libro:mem_axi4_axi:1.0 mem_axi4_axi_0
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_pins mem_axi4_axi_0/s_axi]
set_property -dict [list CONFIG.ACLK 100MHz] [get_bd_cells mem_axi4_axi_0]

puts "Connecting AXI DMA to AXI SmartConnect"
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.MM2S_NUM_OF_SLAVES 1] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S03_AXI] [get_bd_intf_pins axi_dma_0/mm2s_axi]
create_bd_port -dir O -type axi4 s_axi_hp0_fpd
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_ports s_axi_hp0_fpd]

puts "Assigning Addresses and Validating Design"
assign_bd_address
validate_bd_design

puts "Design Created Successfully"
