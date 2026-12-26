set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set repo_out [lindex $argv 1]

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

add_files -norecurse -fileset sources_1 [glob -nocomplain "${repo_ip}/kv260/design/hw/ip/proc_sys_reset.v"]
add_files -norecurse -fileset sources_1 [glob -nocomplain "${repo_ip}/kv260/design/hw/ip/zynq_ultra_ps_e.v"]
add_files -norecurse -fileset sources_1 [glob -nocomplain "${repo_ip}/kv260/design/hw/ip/smartconnect.v"]

add_files -norecurse -fileset constrs_1 [glob -nocomplain "${repo_out}/kv260/design/constrs/system_bd.tcl"]

open_bd_design ${repo_out}/kv260/design/hw/ip/system.bd

make_elaboration_complete

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.0 proc_sys_reset_1
set_property -dict [list CONFIG.PRESET_VAL {0x00000001} CONFIG.RSTACTIVE {1}] [get_bd_cells proc_sys_reset_1]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_clk0 {100MHz}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_ps_irq0 {1}] [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:5.7.0 smartconnect_0

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M00_AXI -type ip -filter {is_dataflow=1} -view src_ip_m00_axi [get_bd_cells horner_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins horner_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M01_AXI -type ip -filter {is_dataflow=1} -view src_ip_m01_axi [get_bd_cells axi_dma_0]
set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {16}] [get_bd_pins axi_dma_0/M_AXIS_MM2S_TDATA]

apply_bd_automation -interface clk -name pl_clk0_clkout -type ip -filter {is_dataflow=1} -view src_ip_clkout [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_clk0 {100MHz}] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

apply_bd_automation -interface rst -name peripheral_aresetn_rst_in -type ip -filter {is_dataflow=1} -view src_ip_rst_in [get_bd_cells proc_sys_reset_1]
set_property -dict [list CONFIG.RSTACTIVE {1}] [get_bd_pins proc_sys_reset_1/peripheral_aresetn]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.15 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat_0]
set_property -dict [list CONFIG.IN0 {axi_dma_0/IRQ]} [get_bd_pins xlconcat_0/in0]
set_property -dict [list CONFIG.IN1 {axi_dma_0/IRQ1}] [get_bd_pins xlconcat_0/in1]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M00_AXI -type ip -filter {is_dataflow=1} -view src_ip_m00_axi [get_bd_cells horner_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins horner_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M01_AXI -type ip -filter {is_dataflow=1} -view src_ip_m01_axi [get_bd_cells axi_dma_0]
set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {16}] [get_bd_pins axi_dma_0/M_AXIS_MM2S_TDATA]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M02_AXI -type ip -filter {is_dataflow=1} -view src_ip_m02_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M03_AXI -type ip -filter {is_dataflow=1} -view src_ip_m03_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M04_AXI -type ip -filter {is_dataflow=1} -view src_ip_m04_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M05_AXI -type ip -filter {is_dataflow=1} -view src_ip_m05_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M06_AXI -type ip -filter {is_dataflow=1} -view src_ip_m06_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M07_AXI -type ip -filter {is_dataflow=1} -view src_ip_m07_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M08_AXI -type ip -filter {is_dataflow=1} -view src_ip_m08_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M09_AXI -type ip -filter {is_dataflow=1} -view src_ip_m09_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M10_AXI -type ip -filter {is_dataflow=1} -view src_ip_m10_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M11_AXI -type ip -filter {is_dataflow=1} -view src_ip_m11_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M12_AXI -type ip -filter {is_dataflow=1} -view src_ip_m12_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M13_AXI -type ip -filter {is_dataflow=1} -view src_ip_m13_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M14_AXI -type ip -filter {is_dataflow=1} -view src_ip_m14_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M15_AXI -type ip -filter {is_dataflow=1} -view src_ip_m15_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M16_AXI -type ip -filter {is_dataflow=1} -view src_ip_m16_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M17_AXI -type ip -filter {is_dataflow=1} -view src_ip_m17_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M18_AXI -type ip -filter {is_dataflow=1} -view src_ip_m18_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M19_AXI -type ip -filter {is_dataflow=1} -view src_ip_m19_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M20_AXI -type ip -filter {is_dataflow=1} -view src_ip_m20_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M21_AXI -type ip -filter {is_dataflow=1} -view src_ip_m21_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M22_AXI -type ip -filter {is_dataflow=1} -view src_ip_m22_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M23_AXI -type ip -filter {is_dataflow=1} -view src_ip_m23_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M24_AXI -type ip -filter {is_dataflow=1} -view src_ip_m24_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M25_AXI -type ip -filter {is_dataflow=1} -view src_ip_m25_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M26_AXI -type ip -filter {is_dataflow=1} -view src_ip_m26_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M27_AXI -type ip -filter {is_dataflow=1} -view src_ip_m27_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M28_AXI -type ip -filter {is_dataflow=1} -view src_ip_m28_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M29_AXI -type ip -filter {is_dataflow=1} -view src_ip_m29_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M30_AXI -type ip -filter {is_dataflow=1} -view src_ip_m30_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M31_AXI -type ip -filter {is_dataflow=1} -view src_ip_m31_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M32_AXI -type ip -filter {is_dataflow=1} -view src_ip_m32_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M33_AXI -type ip -filter {is_dataflow=1} -view src_ip_m33_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M34_AXI -type ip -filter {is_dataflow=1} -view src_ip_m34_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M35_AXI -type ip -filter {is_dataflow=1} -view src_ip_m35_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M36_AXI -type ip -filter {is_dataflow=1} -view src_ip_m36_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M37_AXI -type ip -filter {is_dataflow=1} -view src_ip_m37_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M38_AXI -type ip -filter {is_dataflow=1} -view src_ip_m38_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M39_AXI -type ip -filter {is_dataflow=1} -view src_ip_m39_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M40_AXI -type ip -filter {is_dataflow=1} -view src_ip_m40_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M41_AXI -type ip -filter {is_dataflow=1} -view src_ip_m41_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M42_AXI -type ip -filter {is_dataflow=1} -view src_ip_m42_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M43_AXI -type ip -filter {is_dataflow=1} -view src_ip_m43_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M44_AXI -type ip -filter {is_dataflow=1} -view src_ip_m44_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M45_AXI -type ip -filter {is_dataflow=1} -view src_ip_m45_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M46_AXI -type ip -filter {is_dataflow=1} -view src_ip_m46_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M47_AXI -type ip -filter {is_dataflow=1} -view src_ip_m47_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M48_AXI -type ip -filter {is_dataflow=1} -view src_ip_m48_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M49_AXI -type ip -filter {is_dataflow=1} -view src_ip_m49_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M50_AXI -type ip -filter {is_dataflow=1} -view src_ip_m50_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M51_AXI -type ip -filter {is_dataflow=1} -view src_ip_m51_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M52_AXI -type ip -filter {is_dataflow=1} -view src_ip_m52_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M53_AXI -type ip -filter {is_dataflow=1} -view src_ip_m53_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M54_AXI -type ip -filter {is_dataflow=1} -view src_ip_m54_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M55_AXI -type ip -filter {is_dataflow=1} -view src_ip_m55_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M56_AXI -type ip -filter {is_dataflow=1} -view src_ip_m56_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M57_AXI -type ip -filter {is_dataflow=1} -view src_ip_m57_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M58_AXI -type ip -filter {is_dataflow=1} -view src_ip_m58_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M59_AXI -type ip -filter {is_dataflow=1} -view src_ip_m59_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M60_AXI -type ip -filter {is_dataflow=1} -view src_ip_m60_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M61_AXI -type ip -filter {is_dataflow=1} -view src_ip_m61_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M62_AXI -type ip -filter {is_dataflow=1} -view src_ip_m62_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M63_AXI -type ip -filter {is_dataflow=1} -view src_ip_m63_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M64_AXI -type ip -filter {is_dataflow=1} -view src_ip_m64_axi [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins smartconnect_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M65_AXI -type ip -filter {is_dataflow=1} -view src_ip_m65_axi [get_bd_cells smartconnect_0]
set_property -dict [
