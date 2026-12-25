set_param general.maxThreads 4

# Create a new project or open an existing one
create_project kv260_prj . -part xck26-sfvc784-2LV-c

# Create the design
create_bd_design kv260_design

# Create PS zynq_ultra_ps_e with preset from board
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION "KV260" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_PL_NUM_LANES {4} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ 100.0 [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Create Processor System Reset for PS
create_bd_pin -dir O -from 0 -to 0 rst_ps_init
apply_bd_automation -rule xil_default_uni_rst -config {ClkDisable {3} Hierarchy {"{rst_ps_init /rst_sys_0_peripheral_aresetn[1:0]}"}} [get_bd_pins axi_interconnect_0/rst_sys_0_peripheral_aresetn]

# Create DVI Patron IP
set_repo_path [lindex $argv 0]
create_ip -name dvi_patron_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name dvi_patron_axi_0
set_property -dict [list CONFIG.C_S_AXI_ADDR_WIDTH {32} CONFIG.C_S_AXI_DATA_WIDTH {32}] [get_ips dvi_patron_axi_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axi_interconnect_0/S00_AXI]

# Create Clocking Wizard
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0
set_property CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 25.175 [get_bd_cells clk_wiz_0]
set_property CONFIG.CLKIN1_PERIOD 4 [get_bd_pins clk_wiz_0/clk_in1]
set_property CONFIG.MMCM_DIVCLK_SEL {ClkIn1} [get_bd_cells clk_wiz_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins clk_wiz_0/clk_in1]

# Create Processor System Reset for pixel domain
create_bd_pin -dir O -from 0 -to 0 rst_pixel_init
apply_bd_automation -rule xil_default_uni_rst -config {ClkDisable {3} Hierarchy {"{rst_pixel_init /rst_sys_1_peripheral_aresetn[1:0]}"}} [get_bd_pins clk_wiz_0/rst_sys_1_peripheral_aresetn]

# Connect DVI Patron to SmartConnect
connect_bd_net [get_bd_pins dvi_patron_axi_0/s_axi_aclk] [get_bd_pins clk_wiz_0/clk_out1]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_AXI] [get_bd_intf_pins dvi_patron_axi_0/m_axi]

# Connect TMDs to external ports
create_bd_pin -dir O -from 2 -to 0 tmds0
create_bd_pin -dir O -from 2 -to 0 tmds1
create_bd_pin -dir O -from 2 -to 0 tmds2

# Connect DVI Patron TMDs to SmartConnect
connect_bd_intf_net [get_bd_intf_pins dvi_patron_axi_0/m_tmds] [get_bd_intf_pins axi_interconnect_0/M01_TMDS]

validate_bd_design
