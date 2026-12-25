set_param general.maxThreads 4

open_project -reset kria_kv260_project.xpr

add_files -cflags "-newcode" libro-fpga/libro/dpu_axi_1.0.dcp
add_files -cflags "-newcode" zynq_ultra_ps_e.rbf

add_constrained_table -constrained_table_def xck26-sfvc784-2LV-c.xdc

open_bd_design -view design_1.bd

set_property SEVERITY {INFO} [get_drc_checks RDY_STR_DIS_DEP*]
set_property SEVERITY {INFO} [get_drc_checks UPR_STR_DQ_OVRDEP_*]

create_clock -name pl_clk0 -period 10.000000 -waveform {0.000000 10.000000} [get_ports pl_clk0]

apply_board_preset -board xilinx.com:kv260_som:part0:1.4

create_ip -name axi_smartconnect -vendor xilinx.com -library ip -version 2.1 -define "USE_AXI_SMARTCONNECT=1" -dir /home/user/Downloads/ip_dir -file axi_smartconnect_0

assign_bd_address -net [get_bd_nets M00_AXI] [get_bd_addr_seg -bus_name C_S00_A02_M00_AXI -range 0x00000000 -size 32]
assign_bd_address -net [get_bd_nets S00_A01_FPD] [get_bd_addr_seg -bus_name C_S00_A01_S00_A01_FPD -range 0x10000000 -size 128]

create_ip -name axi_smartconnect -vendor xilinx.com -library ip -version 2.1 -define "USE_AXI_SMARTCONNECT=1" -dir /home/user/Downloads/ip_dir -file axi_smartconnect_1

assign_bd_address -net [get_bd_nets M01_AXI] [get_bd_addr_seg -bus_name C_S00_A02_M01_AXI -range 0x20000000 -size 32]
assign_bd_address -net [get_bd_nets S00_A02_FPD] [get_bd_addr_seg -bus_name C_S00_A02_S00_A02_FPD -range 0x30000000 -size 128]

create_ip -name axi_smartconnect -vendor xilinx.com -library ip -version 2.1 -define "USE_AXI_SMARTCONNECT=1" -dir /home/user/Downloads/ip_dir -file axi_smartconnect_2

assign_bd_address -net [get_bd_nets M02_AXI] [get_bd_addr_seg -bus_name C_S00_A03_M02_AXI -range 0x40000000 -size 32]
assign_bd_address -net [get_bd_nets S00_A03_FPD] [get_bd_addr_seg -bus_name C_S00_A03_S00_A03_FPD -range 0x50000000 -size 128]

create_clocking_wizard -name clk_wiz_0 -clk {pl_clk0} -period {10.000000} -waveform {0.000000 10.000000}

set_property -dict [list CONFIG.ClockOut1ResetType {ASYNC_RESET} CONFIG.ClockOut2ResetType {ASYNC_RESET}] [get_bd_cells clk_wiz_0]

create_clocking_wizard -name clk_wiz_1 -clk {pl_clk0} -period {30.000000} -waveform {0.000000 30.000000}

set_property -dict [list CONFIG.ClockOut1ResetType {ASYNC_RESET} CONFIG.ClockOut2ResetType {ASYNC_RESET}] [get_bd_cells clk_wiz_1]

create_clocking_wizard -name clk_wiz_2 -clk {pl_clk0} -period {60.000000} -waveform {0.000000 60.000000}

set_property -dict [list CONFIG.ClockOut1ResetType {ASYNC_RESET} CONFIG.ClockOut2ResetType {ASYNC_RESET}] [get_bd_cells clk_wiz_2]

create_processor_system_reset -name psreset_0 -proc_system psu_cortexa72rfsoc_0

connect_bd_netlist

make_elaboration_complete

validate_bd_design -fix_nests
