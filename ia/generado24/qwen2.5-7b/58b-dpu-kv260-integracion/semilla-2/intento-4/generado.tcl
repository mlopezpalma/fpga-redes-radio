set_param general.maxThreads 4
create_project kv260_dpu_example . -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# IP Core
ipx::package_root_file libro-fpga/libro:dpu_axi:1.0 ip_dir

# Zynq Ultra PS
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION "2.3" CONFIG.ZYNQ_BOARD_PART "xilinx.com:kv260_som:part0:1.4"] [get_bd_cells zynq_ultra_ps_e_0]
apply_board_preset

# Clocking Wizard
create_bd_cell -type ip -vlnv xilinxtech:ip:clocking_wizard clk_wiz_0
set_property -dict [list CONFIG.PRIMITIVE "PLL" CONFIG.USE_LOCKED "0" CONFIG.REF_JITTER "10" CONFIG.CLKIN1_PERIOD "5.0" CONFIG.CLKOUT1_REQUESTED_OUT_FREQ "300.0" CONFIG.CLKOUT2_REQUESTED_OUT_FREQ "600.0"] [get_bd_cells clk_wiz_0]
set_property clock_type {Master Positive} [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

# Processor System Reset
create_bd_pin -dir O -type reset sys_rst
set_property -dict [list CONFIG.PSU_VERSION "2.3"] [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins sys_rst]

# AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect axi_intercon_0
set_property -dict [list CONFIG.NUM_SI 1 CONFIG.NUM_MI 4] [get_bd_cells axi_intercon_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_intercon_0/S00_AXI]

# DPU IP Connections
create_bd_cell -type ip -vlnv libro-fpga:libro:dpu_axi:1.0 dpu_dpu_0
set_property -dict [list CONFIG.M_AXI_DATA0_ADDR_WIDTH 32 CONFIG.M_AXI_DATA0_DATA_WIDTH 32] [get_bd_cells dpu_dpu_0]
connect_bd_intf_net [get_bd_intf_pins axi_intercon_0/M00_AXI] [get_bd_intf_pins dpu_dpu_0/M_AXI_DATA0]
connect_bd_intf_net [get_bd_intf_pins axi_intercon_0/M01_AXI] [get_bd_intf_pins dpu_dpu_0/M_AXI_DATA1]
connect_bd_intf_net [get_bd_intf_pins axi_intercon_0/M02_AXI] [get_bd_intf_pins dpu_dpu_0/M_AXI_INSTR]

# Interrupt Connection
create_bd_pin -dir O -type interrupt irq
connect_bd_net [get_bd_pins dpu_dpu_0/s_axi_aresetn] [get_bd_pins axi_intercon_0/S01_ASI]
connect_bd_net [get_bd_pins dpu_dpu_0/irq] [get_bd_pins axi_intercon_0/M03_ASI]

# DDR Address Assignment
set_property -dict [list CONFIG.ASSIGNMENT {ddr}] [get_bd_addr_segs /dpu_dpu_0/M_AXI_DATA0/Data*]
set_property -dict [list CONFIG.ASSIGNMENT {ddr}] [get_bd_addr_segs /dpu_dpu_0/M_AXI_DATA1/Data*]
set_property -dict [list CONFIG.ASSIGNMENT {ddr}] [get_bd_addr_segs /dpu_dpu_0/M_AXI_INSTR/Data*]

# Validate Design
validate_bd_design

# Check for critical warnings
if {[catch {check_design -quiet} msg]} {
    puts $msg
}
