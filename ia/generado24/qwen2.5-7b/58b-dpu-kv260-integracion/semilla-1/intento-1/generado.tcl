open_project myKV260Project
set_top libro_fpga
add_files ip_dir/libro/dpu_axi_1_0.hdl -cflags "-Iip_dir/libro"
add_files ip_dir/libro/dpu_axi_1_0.tcl
add_files -tb ip_dir/libro/dpu_axi_1_0_tb.vhd

open_solution "solution1" -part xck26-sfvc784-2LV-c -flow_target vivado -config {maxThreads=4}

set_part xilinx.com:kv260_som:part0:1.4
create_clock -period 10 -name default -waveform {0.005 0.01} [get_nets pl_clk0]

source ip_dir/libro/dpu_axi_1_0.tcl

create_bd_design "design_1"
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0
set_property M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:clocking_wizard:4.1 clock_wiz_0
set_property -dict [list \
    CONFIG.PRIMITIVE {MMCM} \
    CONFIG.CLKIN1_PERIOD 5.000 \
    CONFIG.MMCLK_DIVIDE {3} \
    CONFIG.RESET_TYPE {ACTIVE_HIGH} \
] [get_bd_cells clock_wiz_0]
create_bd_pin -dir O -from 2 -to 0 sys_clk_300M
create_bd_pin -dir O -from 1 -to 0 sys_clk_600M
connect_bd_net [get_bd_pins clock_wiz_0/CLK_OUT1] [get_bd_pins sys_clk_300M]
connect_bd_net [get_bd_pins clock_wiz_0/CLK_OUT2] [get_bd_pins sys_clk_600M]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property -dict [list \
    CONFIG.C_AUX_RESET_HIGH {1} \
    CONFIG.C_EXT_RST_WIDTH {2} \
] [get_bd_cells proc_sys_reset_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list \
    CONFIG.NUM_MI 3 \
    CONFIG.S_AXI_HP0_ADDR_WIDTH 16 \
    CONFIG.S_AXI_HP1_ADDR_WIDTH 16 \
    CONFIG.S_AXI_HPC0_ADDR_WIDTH 16 \
] [get_bd_cells axi_interconnect_0]
create_bd_pin -dir O s_axi_hp0
create_bd_pin -dir O s_axi_hp1
create_bd_pin -dir O s_axi_hpc0

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 dpu_interconnect_0
set_property -dict [list \
    CONFIG.NUM_SI 3 \
] [get_bd_cells dpu_interconnect_0]
create_bd_pin -dir I dpu_DPU0_M_AXI_DATA0
create_bd_pin -dir I dpu_DPU0_M_AXI_DATA1
create_bd_pin -dir I dpu_DPU0_M_AXI_INSTR

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 smartconnect_0
set_property -dict [list \
    CONFIG.NUM_MI 3 \
] [get_bd_cells smartconnect_0]
create_bd_pin -dir O s_axi_hp0
create_bd_pin -dir O s_axi_hp1
create_bd_pin -dir O s_axi_hpc0

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins clock_wiz_0/CLK_IN1]
connect_bd_net [get_bd_pins clock_wiz_0/sys_clk_300M] [get_bd_pins dpu_interconnect_0/S_AXI_ACLK]
connect_bd_net [get_bd_pins clock_wiz_0/sys_clk_600M] [get_bd_pins smartconnect_0/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins proc_sys_reset_0/slowest_sync_reset]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPM0_S00_AXI_ACLK] [get_bd_pins smartconnect_0/ACLK]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_ACLK] [get_bd_pins smartconnect_0/ACLK]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPM1_S00_AXI_ACLK] [get_bd_pins smartconnect_0/ACLK]

connect_bd_intf_net -intf_net dpu_DPU0_M_AXI_DATA0 [get_bd_intf_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI]
connect_bd_intf_net -intf_net dpu_DPU0_M_AXI_DATA1 [get_bd_intf_pins dpu_interconnect_0/M_AXI_HPM0_S00_AXI]
connect_bd_intf_net -intf_net dpu_DPU0_M_AXI_INSTR [get_bd_intf_pins dpu_interconnect_0/M_AXI_HPC0_S01_AXI]

connect_bd_net [get_bd_pins smartconnect_0/S_AXI_HP0] [get_bd_pins axi_interconnect_0/S00_AXI]
connect_bd_net [get_bd_pins smartconnect_0/S_AXI_HP1] [get_bd_pins axi_interconnect_0/M00_AXI]
connect_bd_net [get_bd_pins smartconnect_0/S_AXI_HPC0] [get_bd_pins axi_interconnect_0/M01_AXI]

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins dpu_interconnect_0/irq]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_AWADDR] [get_bd_pins axi_interconnect_0/S01_AXI_awaddr]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_ARADDR] [get_bd_pins axi_interconnect_0/S01_AXI_araddr]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_WDATA] [get_bd_pins axi_interconnect_0/S01_AXI_wdata]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_ARVALID] [get_bd_pins axi_interconnect_0/S01_AXI_arvalid]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_AWVALID] [get_bd_pins axi_interconnect_0/S01_AXI_awvalid]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_WVALID] [get_bd_pins axi_interconnect_0/S01_AXI_wvalid]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_BREADY] [get_bd_pins axi_interconnect_0/S01_AXI_bready]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_ARREADY] [get_bd_pins axi_interconnect_0/S01_AXI_arready]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_AWREADY] [get_bd_pins axi_interconnect_0/S01_AXI_awready]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_WREADY] [get_bd_pins axi_interconnect_0/S01_AXI_wready]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_BVALID] [get_bd_pins axi_interconnect_0/S01_AXI_bvalid]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_RDATA] [get_bd_pins axi_interconnect_0/S01_AXI_rdata]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_RREADY] [get_bd_pins axi_interconnect_0/S01_AXI_rready]
connect_bd_net [get_bd_pins dpu_interconnect_0/M_AXI_HPC0_S00_AXI_RVALID] [get_bd_pins axi_interconnect_0/S01_AXI_rvalid]

set_property -dict [list \
    CONFIG.ASSIGN_TO_MEMORY {true} \
    CONFIG.ASSIGN_TO_PL_PERIPHERAL {true} \
] [get_bd_addr_segs zynq_ultra_ps_e_0/ps peripheral/DDR]
validate_bd_design -no_auto_fix

exit
