set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog

read_ip ${ip_repo}/libro-fpga/libro/suma_ventana_sv_axi/1.0
set_instance_name suma_ventana_sv_0
apply_bd_automation -rule xilinx.com:bd_rule:smartconnect -config {make_netslaves {2} make_netslaves {0}} [get_bd_intf_pins suma_ventana_sv_0/s_axi]
set_property clocking_region X1Y4 [get_bd_pins suma_ventana_sv_0/aclk]
set_property clocking_region X1Y4 [get_bd_pins suma_ventana_sv_0/aresetn]
set_property -dict [list CONFIG.AXI_Data_Width 32] [get_bd_intf_pins suma_ventana_sv_0/M_AXI_HPM0_FPD]

create_block_design kv260
add_instance zynq_ultra_ps_e 1.0
set_property -dict [list CONFIG.PRESET {kv260_som}] [get_filesets [current_fileset]]
add_interface M_AXI_HPM0_FPD port M_AXI_HPM0_FPD master
set_property -dict [list CONFIG.AXI_Data_Width 32] [get_ports M_AXI_HPM0_FPD]
create_port pl_clk0 100000000
create_port pl_ps_irq0 1

add_instance proc_sys_reset 1.0
add_interface ps_0_mm2s_axi port ps_0_mm2s_axi master
set_property -dict [list CONFIG.C_S_AXI_ACLK_FREQ_HZ 100000000] [get_ports pl_clk0]
create_port aresetn 1

add_instance xdma 1.0
add_interface axi_dma_s2mm_mm2s_s_axis_tdata port s_axis_x master
set_property -dict [list CONFIG.TDATA_NUM_BYTES {2}] [get_ports s_axis_x]
add_interface axi_dma_s2mm_mm2s_s_axis_tdata port s_axis_y master
set_property -dict [list CONFIG.TDATA_NUM_BYTES {2}] [get_ports s_axis_y]
add_interface axi_dma_s2mm_mm2s_m_axis_tdata port m_axis_y slave
set_property -dict [list CONFIG.TDATA_NUM_BYTES {2}] [get_ports m_axis_y]
create_port aclk 100000000
create_port aresetn 1

add_instance xlconcat 1.0
add_interface interrupt port interrupt master
connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins xlconcat/in_0]

validate_bd_design
save_bd_design
