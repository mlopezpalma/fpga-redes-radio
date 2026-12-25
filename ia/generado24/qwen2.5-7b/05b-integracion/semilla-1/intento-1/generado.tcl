set_param general.maxThreads 4
read_ip [lindex $argv 0]
create_project -force kv260 kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
update_compile_order -fileset sources_1
create_bd_design kv260
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {include_ps 1 include_memory_initiation_interface 0 include_clk_debug 0 include_m_axi_cpu_interconnect 0 include_periph_mem_if 0 include_ps_vip_instance 0 includexab 0 } [get_bd_schematics kv260]
set_property PRESET_DEVICE_FAMILY "zynq" [get_bd_cells zynq_ultra_ps_e_0]
set_property M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
set_property CONFIG.Clk0Source {PL Clock 0} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_ARUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_AWUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_RUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_WUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_BUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.ACLKEN_SRC {PL ACLKEN} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.ARSTEN_SRC {PS U ARTEN} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_ARUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_AWUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_RUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_WUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_BUSER_WIDTH 16 [get_bd_cells zynq_ultra_ps_e_0]
create_ip -name proc_sys_reset -version 5.0 -vendor xilinx.com -library ip -module_name ps_rst
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps_rst_0
create_ip -name smartconnect -version 1.0 -vendor xilinx.com -library ip -module_name SC
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 SC_0
create_bd_pin -dir I -type rst aresetn
create_bd_pin -dir I -type clk aclk
create_bd_pin -dir O -type axis m_axis_y
create_bd_pin -dir I -type axis s_axis_x
create_bd_pins fifo_sinc_0/s_axi {aresetn aclk}
apply_bd_automation -rule xilinx.com:bd_rule:fifo_generator -config {dual_port 1 axi4stream 1} [get_bd_intf_pins fifo_sinc_0/s_axi]
set_property CONFIG.READ_DEPTH 16 [get_bd_intf_pins fifo_sinc_0/m_axis]
connect_bd_intf_net [get_bd_intf_pins SC_0/M00_AXIS] [get_bd_intf_pins fifo_sinc_0/m_axis]
connect_bd_intf_net [get_bd_intf_pins fifo_sinc_0/s_axi] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_ARESETN]
connect_bd_intf_net [get_bd_intf_pins fifo_sinc_0/s_axi] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_ACLK]
connect_bd_intf_net [get_bd_intf_pins s_axis_x] [get_bd_intf_pins fifo_sinc_0/s_axis]
connect_bd_pin [get_bd_pins aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_pin [get_bd_pins aresetn] [get_bd_pins ps_rst_0/lpd_arst_n]
assign_bd_address
validate_bd_design
save_bd_design
close_project
create_project kv260 kv260 -part xck26-sfvc784-2LV-c
add_files [lindex $argv 0] -fileset sources_1
update_compile_order -fileset sources_1
launch_runs synth_1
wait_on_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
close_project
