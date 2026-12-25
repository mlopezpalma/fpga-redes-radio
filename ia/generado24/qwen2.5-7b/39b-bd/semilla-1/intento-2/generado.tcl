set_param general.maxThreads 4

create_project my_project kv260_som -part xck26-sfvc784-2LV-c

if {[file isdirectory [lindex $argv 0]]} {
    error "El script se para con un error: El argumento debe ser el nombre del archivo IP, no un directorio."
}

read_ip [lindex $argv 0]

create_bd_design "design_1"

set_property board_part xilinx.com:kv260_som:part0:1.4 [current_fileset]

apply_board_preset zynq_ultra_ps_e -name kv260_som

create_bd_cell -type ip -vlnv libro-fpga:libro:svpwm_axi:1.0 "u_svpwm_axi"

set_property -dict [list CONFIG.AxiVersion {4} CONFIG.Preset {kv260_som}] [get_bd_cells u_svpwm_axi]

create_bd_port -dir O -from 3 -to 0 M_AXI_HPM0_FPD
create_bd_port -dir I -name pl_clk0 -type clk
set_property clock_type periph_perclkgate [get_bd_ports pl_clk0]
set_property edge BOTH [get_bd_ports pl_clk0]
create_bd_port -dir O -name pl_ps_irq0

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_fifo_mm_s "u_axi_fifo_mm_s"
connect_bd_net [get_bd_pins u_svpwm_axi/s_axis_v] [get_bd_pins u_axi_fifo_mm_s/axis_data_in_tdata]
connect_bd_net [get_bd_pins u_axi_fifo_mm_s/m_axis_c] [get_bd_pins u_svpwm_axi/s_axis_c]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat "u_xlconcat"
add_instance xlconcat_0 0
add_interconnect 1425836797 [list {u_axi_fifo_mm_s/axis_data_in_tvalid} {u_xlconcat/din[0]}]
add_interconnect 1425836797 [list {u_svpwm_axi/s_axis_c_valid} {u_xlconcat/din[1]}]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset "u_proc_sys_reset"
set_property CONFIG.C_AUX_RST_WIDTH 0 [get_bd_cells u_proc_sys_reset]
connect_bd_net [get_bd_pins u_svpwm_axi/srst] [get_bd_pins u_proc_sys_reset/peripheral_aresetn]

create_bd_port -dir O -name pwm_a
create_bd_port -dir O -name pwm_b
create_bd_port -dir O -name pwm_c

connect_bd_net [get_bd_pins u_svpwm_axi/pwm_a] [get_bd_ports pwm_a]
connect_bd_net [get_bd_pins u_svpwm_axi/pwm_b] [get_bd_ports pwm_b]
connect_bd_net [get.bd_pins u_svpwm_axi/pwm_c] [get_bd_ports pwm_c]

connect_bd_net [get_bd_pins u_xlconcat/dout] [get_bd_ports pl_ps_irq0]
connect_bd_net [get_bd_pins u_xlconcat/clk] [get_bd_pins pl_clk0]
connect_bd_net [get_bd_pins u_xlconcat/srst] [get_bd_pins u_proc_sys_reset/peripheral_reset]

apply_bd_automation -rule xilinx.com:bd_templating:addr_seg:all [get_bd_addr_segs {u_axi_fifo_mm_s/m_axis_ar}] [get_bd_addr_segs {u_axi_fifo_mm_s/m_axis_r}]

assign_bd_address
validate_bd_design

set_property top design_1 [current_fileset]
update_compile_order -fileset sources_1
launch_runs synth_1
wait_on_run synth_1
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1
