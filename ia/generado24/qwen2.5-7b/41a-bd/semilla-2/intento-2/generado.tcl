set_param general.maxThreads 4
create_project kv260_stereo_sad_axi kv260_stereo_sad_axi -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
update_compile_order -fileset sources_1

create_bd_design "design_1"
apply_bd_automation -rule xilinx.com:bd_rule:ps -config {make_external "No" include_in_build "Yes" use_vld "1"} -dir / -mode newbl [get_bd_cells zynq_ultra_ps_e]
set_property PRESET_TYPE KV260_SOM [get_bd_cells zynq_ultra_ps_e]
set_property CONFIG.PCW_FPGA_Clk0_FREQ {100000000} [get_bd_cells zynq_ultra_ps_e]
set_property M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 axi_interconnect_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_s_axis_par
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_m_axis_disp

set_property -dict [list CONFIG.C_FIFO_DEPTH {512} CONFIG.FIFO_READ_LATENCY {1}] [get_bd_cells axis_data_fifo_s_axis_par]
set_property -dict [list CONFIG.C_FIFO_DEPTH {512} CONFIG.FIFO_READ_LATENCY {1}] [get_bd_cells axis_data_fifo_m_axis_disp]

connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_AXI] [get_bd_intf_cells axis_data_fifo_s_axis_par/s_axis]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_m_axis_disp/m_axis] [get_bd_intf_pins axi_interconnect_0/S02_AXI]

set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports pl_clk0]
set_property -dict [list CONFIG.PRIMITIVE {smartconnect_v1_0} CONFIG.ENABLE_ADVANCED_OPTIONS {true} CONFIG.ASSIGN_FANOUT_NETS {false}] [get_bd_cells axi_interconnect_0]

apply_bd_automation -rule xilinx.com:bd_rule:clik_auto -config {connect_to_axi_intfc {0} connect_to_synth {1}} [get_bd_intf_pins axis_data_fifo_s_axis_par/s_axis]
apply_bd_automation -rule xilinx.com:bd_rule:clik_auto -config {connect_to_axi_intfc {0} connect_to_synth {1}} [get_bd_intf_pins axis_data_fifo_m_axis_disp/m_axis]

set_property -dict [list CONFIG.ASSIGN_TO Parent Node] [get_bd_ports pl_clk0]
apply_bd_automation -rule xilinx.com:bd_rule:address -config {ignore_address {0} use_default_addressing {0}} [get_bd_addr_segs axi_interconnect_0/M01_AW]

assign_bd_address
validate_bd_design
