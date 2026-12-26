set_param general.maxThreads 4

# Set the project directory and repository path based on the arguments passed to the script.
set repo_dir [lindex $argv 0]
set proj_dir [lindex $argv 1]

# Create a new Vivado project for the KV260 design.
create_project kv260_mod_demod ${proj_dir} -part xck26-sfvc784-2LV-c

# Read the IP cores from the repository.
read_ip ${repo_dir}/libro-fpga/libro/mod_qpsk_axi/1.0
read_ip ${repo_dir}/libro-fpga/libro/demod_qpsk_axi/1.0

# Set the module name for the design.
set_module_property NAME kv260_mod_demod

# Create a new BD design.
create_bd_design "kv260_mod_demod"

# Add Zynq Ultra PS and AXI SmartConnect to the design.
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION "2.1" [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_templated [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property CONFIG.NUM_MI 1 [get_bd_cells axi_interconnect_0]
set_property CONFIG.NUM_SI 2 [get_bd_cells axi_interconnect_0]

# Create mod_qpsk_axi IP instance and connect it to the AXI SmartConnect.
create_bd_cell -type ip -vlnv ${repo_dir}/libro-fpga/libro/mod_qpsk_axi:1.0 mod_qpsk_axi_0
set_property CONFIG.aclk [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_cells mod_qpsk_axi_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_pins mod_qpsk_axi_0/s_axi]

# Create demod_qpsk_axi IP instance and connect it to the AXI SmartConnect.
create_bd_cell -type ip -vlnv ${repo_dir}/libro-fpga/libro/demod_qpsk_axi:1.0 demod_qpsk_axi_0
set_property CONFIG.aclk [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_cells demod_qpsk_axi_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins demod_qpsk_axi_0/s_axi]

# Connect mod_qpsk_axi m_axis_d to demod_qpsk_axi s_axis_iq.
connect_bd_intf_net [get_bd_intf_pins mod_qpsk_axi_0/m_axis_d] [get_bd_intf_pins demod_qpsk_axi_0/s_axis_iq]

# Create AXI SmartConnect interface connections.
create_bd_pin -dir O -type axi4s M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_AXI] [get_bd_intf_pins M_AXI_HPM0_FPD]

# Create Processor System Reset and connect it to the IP instances.
create_bd_pin -dir O -type rst peripheral_aresetn
set_property CONFIG.AS_PERIPHERAL_ARESETN [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn] [get_bd_cells mod_qpsk_axi_0]
set_property CONFIG.AS_PERIPHERAL_ARESETN [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn] [get_bd_cells demod_qpsk_axi_0]

# Create and connect AXI SmartConnect to Processor System.
create_bd_pin -dir O -type axi4s s_axi
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_ACLK] [get_bd_pins mod_qpsk_axi_0/aclk]
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_ARESETN] [get_bd_pins mod_qpsk_axi_0/aresetn]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI]

# Create and connect AXI SmartConnect to demod_qpsk_axi.
create_bd_pin -dir O -type axi4s s_axi
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_ACLK] [get_bd_pins demod_qpsk_axi_0/aclk]
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_ARESETN] [get_bd_pins demod_qpsk_axi_0/aresetn]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins demod_qpsk_axi_0/s_axi]

# Make the interface connections external.
make_bd_intf_pins_external [get_bd_intf_pins M_AXI_HPM0_FPD]
make_bd_pin_external [get_bd_pins s_axi]

# Assign addresses and validate design.
assign_bd_address -offset 0x40000000 -range 256MB [get_bd_addr_segs {M_AXI_HPM0_FPD/Reg }]
validate_bd_design

puts "Design created, validated, and all IPs are mapped to M_AXI_HPM0_FPD."
