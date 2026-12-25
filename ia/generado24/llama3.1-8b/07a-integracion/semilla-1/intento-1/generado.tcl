set_param general.maxThreads 4
current_project -nogui .

set repo_ip [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project -nogui kv260_design ${output_dir}/kv260_design.xpr -part xck26-sfvc784-2LV-c

add_files -norecurse -fileset sources_1 [glob -nocomplain ${repo_ip}/kv260/design/kv260.bd]
update_compile_order -fileset sources_1

new_board_part -board_part {xilinx.com:kv260_som:part0:1.4} -name kv260_design

add_files -norecurse -fileset sim_1 [glob -nocomplain ${repo_ip}/kv260/design/kv260.bd]

make_elaboration_complete

create_bd_design -name kv260_design
open_bd_design ${output_dir}/kv260_design.srcs/sources_1/bd/kv260_design/kv260_design.bd

add_bd_interface -interface axi [get_bd_nets M_AXI_HPM0_FPD] -name M_AXI_HPM0_FPD
add_bd_intf_port -mode master -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI_HPM0_FPD

make_bd_hw_def_file -type target hw_def_files/kv260_design.hwdef

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:9.8 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS7_M_AXI_GP0_DATA_WIDTH {32} CONFIG.PS7_S_AXI_ACP_DATA_WIDTH {128} CONFIG.PS7_M_AXI_GP0_ID_WIDTH {6} CONFIG.PS7_S_AXI_ACP_ID_WIDTH {4}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.M00_AXI_DATA_WIDTH {32} CONFIG.M00_AXI_ID_WIDTH {6}] [get_bd_intf_pins M00_AXI_HPM0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.4 smartconnect_0
set_property -dict [list CONFIG.S00_AXI_DATA_WIDTH {32} CONFIG.S00_AXI_ID_WIDTH {6}] [get_bd_intf_pins S00_AXI_HP0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.1 axi_dma_0
set_property -dict [list CONFIG.M_AXIS_MM2S_DATA_WIDTH {16} CONFIG.S_AXIS_S2MM_DATA_WIDTH {16}] [get_bd_intf_pins M_AXIS_MM2S]
set_property -dict [list CONFIG.S_AXI_LITE_DATA_WIDTH {32}] [get_bd_intf_pins S_AXI_LITE]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

apply_bd_automation -interface clk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins pl_clk0/aclk]
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins peripheral_aresetn/aresetn]

apply_bd_automation -interface aclk -name AUTO_CLK__PL_CLK0 -filter IP
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins
