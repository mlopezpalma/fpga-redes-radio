set_param general.maxThreads 4
set repo [lindex $argv 0]
set projDir [lindex $argv 1]

create_project kv260_qpsk_example $projDir -part xck26-sfvc784-2LV-c

read_ip $repo/libro-fpga/ip/xilinx.com:libro:mod_qpsk_axi:1.0
read_ip $repo/libro-fpga/ip/xilinx.com:libro:demod_qpsk_axi:1.0

set_property -dict [list CONFIG.aclk {pl_clk0}] [get_files mod_qpsk_axi_0.xdc]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.s_axis_d_TDATA_WIDTH {8}] [get_files demod_qpsk_axi_0.xdc]

update_compile_order -fileset sources_1

create_bd_design "design_1"
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {m00_AXI {M_AXI_HPM0_FPD}} [get_bd_cells design_1]
create_bd_pin -dir O -type axi4s s_axis_d
create_bd_pin -dir O -type axi4 m_axis_iq
set_property -dict [list CONFIG.FPGA интерфейс {pl_clk0} CONFIG.Peripheral Reset {peripheral_aresetn}] [get_bd_cells design_1]
make_bd_intf_pins_external [get_bd_intf_nets processing_system7_0_M_AXI_HPM0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.NUM_SI {1}] [get_bd_cells axi_interconnect_0]
create_bd_pin -dir O -type axi4 s_axi
create_bd_pin -dir I -type axi4 m_axis_iq
connect_bd_intf_net [get_bd_intf_nets mod_qpsk_axi_0_s_axi] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_nets demod_qpsk_axi_0_m_axis_z] [get_bd_intf_pins axi_interconnect_0/M00_AXIS]

create_bd_pin -dir O -type axi4 m_axis_d
make_bd_intf_pins_external [get_bd_intf_nets m_axis_d]
create_bd_pin -dir I -type axi4 s_axis_iq
make_bd_pins_external [get_bd_pins s_axis_iq]

set_property -dict [list CONFIG.NUM_MI {1} CONFIG.NUM_SI {1}] [get_bd_cells axi_interconnect_0]
assign_bd_address [get_bd_addr_segs design_1/processing_system7_0/M_AXI_HPM0_FPD]

validate_bd_design

save_bd_design
