set_param general.maxThreads 4

set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force -dir $out_dir

add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_ip {kv260/xilinx/zynq_ultra_ps_e/*}]

make_wrapper -filespec "kv260.xpr" -top kv260 -prefix kv260
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_ip {kv260/proc_sys_reset/*}]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_ip {kv260/SmartConnect/*}]

update_compile_order -fileset sources_1

create_bd_design -name kv260_design
make_bd_layout -design kv260_design

apply_bd_automation -interface clk -name auto_rst_clk_wiz_100M -type rst -filter IP -param "clk_name pl_clk0" -param "rst_name pl_resetn" 
apply_bd_automation -interface clk -name auto_pl_clk_wiz_100M -type clk -filter IP -param "clk_name pl_clk0" 

add_bd_interface -bv name pl_clk0
add_bd_intf_pin -intf_name pl_clk0 -pin aclk -direction input
add_bd_intf_pin -intf_name pl_clk0 -pin aresetn -direction input

apply_bd_automation -interface axi -name auto_pl_axi_wizard_M00_AXI -type ip -filter AXI Interconnect  -param "M00_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_interface -bv name mac_0
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_S00_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "S00_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output

apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

assign_bd_address -net {pl_clk0_aclk [get_bd_addr_spaces /kv260/design_1/M_AXI_HPM0_FPD]}
assign_bd_address -net {pl_resetn [get_bd_addr_spaces /kv260/design_1/M_AXI_HPM0_FPD]}

add_axi_dma -name axi_dma_0 -design_name kv260_design -intf_m2s s_axis_ab -intf_s2mm m_axis_acc -axi_data_width {32 64} -scatter_gather 0

make_bd_layout -design kv260_design

apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M00_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M00_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

update_compile_order -fileset sources_1

generate_target all [get_files kv260_design.srcs/sources_1/bd/kv260_design/kv260_design.bd]
export_design -action open_project -dir $out_dir
