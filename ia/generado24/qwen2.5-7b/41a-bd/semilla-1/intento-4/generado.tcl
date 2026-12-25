set_param general.maxThreads 4
create_project -force kv260_sad_axi kv260_sad_axi -part xck26-sfvc784-2LV-c
set argv1 [lindex $argv 0]
read_ip $argv1/xilinxip_v1_20/sad_axis
generate_target all [get_files $argv1/xilinxip_v1_20/sad_axis.xci]
read_xdc kv260_sad_axi.xdc -quiet
create_bd_design sad_axi
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {has_debug_interface {false} has_debug_module {false}} [get_bd_cells zynq_ultra_ps_e]
create_bd_port -dir I -type axi4s ext_s_axis_par
create_bd_port -dir O -type axi4s ext_m_axis_disp
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_par
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_disp
set_property -dict [list CONFIG.TDATA_NUM_BYTES {8} CONFIG.FIFO_DEPTH {512}] [get_bd_cells axis_data_fifo_par]
set_property -dict [list CONFIG.TDATA_NUM_BYTES {8} CONFIG.FIFO_DEPTH {512}] [get_bd_cells axis_data_fifo_disp]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins axis_data_fifo_par/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_disp/M_AXIS] [get_bd_intf_pins zynq_ultra_ps_e/AXI_IPCLKS/pl_clk0]
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports ext_s_axis_par]
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports ext_m_axis_disp]
apply_bd_automation -rule xilinx.com:bd_rule:sc_port -config {ScBus40Bit {false} ScAddrMaps {}} [get_bd_intf_pins SmartConnect0/M_S00_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:proc_sys_reset -config {bus_master_periph {true} bus_master_user {false} interconnect_aresetn {interconnect_aresetn} peripheral_aresetn {peripheral_aresetn}} [get_bd_cells proc_sys_reset_interconnect]
validate_bd_design
