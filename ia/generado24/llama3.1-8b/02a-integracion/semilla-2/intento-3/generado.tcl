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

apply_bd_automation -interface axi -name auto_mac_0_wizard_M01_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M01_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M02_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M02_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M03_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M03_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M04_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M04_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M05_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M05_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M06_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M06_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M07_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M07_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M08_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M08_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M09_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M09_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M10_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M10_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M11_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M11_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M12_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M12_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M13_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M13_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M14_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M14_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M15_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M15_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M16_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M16_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M17_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M17_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M18_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M18_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M19_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M19_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M20_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M20_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M21_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M21_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M22_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M22_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M23_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M23_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M24_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M24_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M25_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M25_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M26_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M26_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M27_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M27_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M28_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M28_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M29_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M29_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M30_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M30_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M31_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M31_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M32_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M32_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M33_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M33_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M34_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M34_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M35_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M35_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M36_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M36_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M37_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M37_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M38_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M38_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M39_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M39_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M40_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M40_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M41_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M41_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M42_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M42_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M43_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M43_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M44_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M44_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M45_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M45_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M46_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M46_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M47_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M47_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M48_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M48_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M49_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M49_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M50_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M50_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M51_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M51_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M52_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M52_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M53_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M53_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M54_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M54_AXI M_AXI_HPM0_FPD" 
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M55_AXI -type ip -filter libro-fpga:libro:mac_axi:1.0 -param "M55_AXI M_AXI_HPM0_FPD
