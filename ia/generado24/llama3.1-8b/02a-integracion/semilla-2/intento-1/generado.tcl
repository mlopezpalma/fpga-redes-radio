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

apply_bd_automation -interface axi -name auto_pl_axi_wizard_M00_AXI -type ip -filter AXI Interconnect  -param "M00_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_interface -bv name pl_clk0
add_bd_intf_pin -intf_name pl_clk0 -pin aclk -direction input
add_bd_intf_pin -intf_name pl_clk0 -pin aresetn -direction input

add_bd_interface -bv name mac_0
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input
add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output

apply_bd_automation -interface axi -name auto_mac_0_wizard_S00_AXI -type ip -filter AXI Interconnect  -param "S00_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M00_AXI -type ip -filter AXI Interconnect  -param "M00_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M01_AXI -type ip -filter AXI Interconnect  -param "M01_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M02_AXI -type ip -filter AXI Interconnect  -param "M02_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M03_AXI -type ip -filter AXI Interconnect  -param "M03_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M04_AXI -type ip -filter AXI Interconnect  -param "M04_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M05_AXI -type ip -filter AXI Interconnect  -param "M05_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M06_AXI -type ip -filter AXI Interconnect  -param "M06_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M07_AXI -type ip -filter AXI Interconnect  -param "M07_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M08_AXI -type ip -filter AXI Interconnect  -param "M08_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M09_AXI -type ip -filter AXI Interconnect  -param "M09_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M10_AXI -type ip -filter AXI Interconnect  -param "M10_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M11_AXI -type ip -filter AXI Interconnect  -param "M11_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M12_AXI -type ip -filter AXI Interconnect  -param "M12_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M13_AXI -type ip -filter AXI Interconnect  -param "M13_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M14_AXI -type ip -filter AXI Interconnect  -param "M14_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M15_AXI -type ip -filter AXI Interconnect  -param "M15_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M16_AXI -type ip -filter AXI Interconnect  -param "M16_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M17_AXI -type ip -filter AXI Interconnect  -param "M17_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M18_AXI -type ip -filter AXI Interconnect  -param "M18_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M19_AXI -type ip -filter AXI Interconnect  -param "M19_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M20_AXI -type ip -filter AXI Interconnect  -param "M20_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M21_AXI -type ip -filter AXI Interconnect  -param "M21_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M22_AXI -type ip -filter AXI Interconnect  -param "M22_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M23_AXI -type ip -filter AXI Interconnect  -param "M23_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M24_AXI -type ip -filter AXI Interconnect  -param "M24_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M25_AXI -type ip -filter AXI Interconnect  -param "M25_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M26_AXI -type ip -filter AXI Interconnect  -param "M26_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M27_AXI -type ip -filter AXI Interconnect  -param "M27_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M28_AXI -type ip -filter AXI Interconnect  -param "M28_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M29_AXI -type ip -filter AXI Interconnect  -param "M29_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M30_AXI -type ip -filter AXI Interconnect  -param "M30_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M31_AXI -type ip -filter AXI Interconnect  -param "M31_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M32_AXI -type ip -filter AXI Interconnect  -param "M32_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M33_AXI -type ip -filter AXI Interconnect  -param "M33_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M34_AXI -type ip -filter AXI Interconnect  -param "M34_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M35_AXI -type ip -filter AXI Interconnect  -param "M35_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M36_AXI -type ip -filter AXI Interconnect  -param "M36_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M37_AXI -type ip -filter AXI Interconnect  -param "M37_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M38_AXI -type ip -filter AXI Interconnect  -param "M38_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M39_AXI -type ip -filter AXI Interconnect  -param "M39_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M40_AXI -type ip -filter AXI Interconnect  -param "M40_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M41_AXI -type ip -filter AXI Interconnect  -param "M41_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M42_AXI -type ip -filter AXI Interconnect  -param "M42_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M43_AXI -type ip -filter AXI Interconnect  -param "M43_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M44_AXI -type ip -filter AXI Interconnect  -param "M44_AXI M_AXI_HPM0_FPD" 
apply_bd_automation -interface rst -name auto_rst_ps_wiz_100M -type rst -filter IP -param "rst_name peripheral_aresetn" 

add_bd_intf_pin -intf_name mac_0 -pin m_axi -direction output
add_bd_intf_pin -intf_name mac_0 -pin s_axi -direction input

apply_bd_automation -interface axi -name auto_mac_0_wizard_M45_AXI -type ip -filter AXI Interconnect  -param "M45_AXI M
