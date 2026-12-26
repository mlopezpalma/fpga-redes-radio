set_param general.maxThreads 4

# Obtener los argumentos de entrada
set repo_ip [lindex $argv 0]
set repo_out [lindex $argv 1]

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

add_files -norecurse ${repo_ip}/kv260/design/hw/ip/proc_sys_reset.v
add_files -norecurse ${repo_ip}/kv260/design/hw/ip/zynq_ultra_ps_e.v
add_files -norecurse ${repo_ip}/kv260/design/hw/ip/smartconnect.v

open_bd_design ${repo_out}/kv260/design/hw/ip/system.bd

make_elaboration_complete

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.0 proc_sys_reset_1
set_property -dict [list CONFIG.PRESET_VAL {0x00000001} CONFIG.RSTACTIVE {1}] [get_bd_cells proc_sys_reset_1]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_clk0 {100MHz}] [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:5.7.0 smartconnect_0

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M00_AXI -type ip -filter {is_dataflow=1} -view src_ip_m00_axi [get_bd_cells horner_0]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_pins horner_0/S_AXI_AWADDR]

apply_bd_automation -interface axi -name M_AXI_HPM0_FPD_M01_AXI -type ip -filter {is_dataflow=1} -view src_ip_m01_axi [get_bd_cells axi_dma_0]
set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {16}] [get_bd_pins axi_dma_0/M_AXIS_MM2S_TDATA]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.15 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat_0]
set_property -dict [list CONFIG.IN0 {axi_dma_0/IRQ}] [get_bd_pins xlconcat_0/in0]
set_property -dict [list CONFIG.IN1 {axi_dma_0/IRQ1}] [get_bd_pins xlconcat_0/in1]

assign_bd_address
validate_bd_design
save_bd_design
