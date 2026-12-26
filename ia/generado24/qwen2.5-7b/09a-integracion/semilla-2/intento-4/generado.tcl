set_param general.maxThreads 4
set repoPath [lindex $argv 0]
set outputDir [lindex $argv 1]

create_project kv260 ${outputDir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
add_files ${repoPath}/kv260.xsa

create_bd_design kv260
apply_bd_automation -rule xil_default_adaptor_blackbox -config {address_offset 32} -dir / [get_fileset sources_1]

# Add zynq_ultra_ps_e component
set zynqComponent [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq]
set_property -dict [list CONFIG.PCW_IMPORT_BOARD_PART {xilinx.com:kv260_som:part0:1.4}] $zynqComponent
set_property -dict [list CONFIG.PCW_M_AXI_HPM0_FPD_ADDR_WIDTH {32} CONFIG.PCW_PL2PL_CLK_FREQ {100000000}] $zynqComponent
set_property CONFIG.PCW_PL2PL_ENABLE true $zynqComponent
set_property CONFIG.PCW_PL2PL_I2C_BASEADDR 0x78 $zynqComponent
set_property CONFIG.PCW_PL2PL_I2C_ADDR 0x34 $zynqComponent
set_property CONFIG.PCW_PL2PL_RESET_INVERT false $zynqComponent
set_property CONFIG.PCW_PL2PL_ENABLE true $zynqComponent
set_property CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ 100 $zynqComponent
set_property CONFIG.PCW_FPGA2_PERIPHERAL_FREQMHZ 100 $zynqComponent

# Add proc_sys_reset component
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset reset

# Add SmartConnect component
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $sc
apply_bd_automation -rule xil_default_adaptor_blackbox -config {address_offset 32} -dir / [get_fileset sources_1]

# Add arbitro_axi component
create_bd_cell -type ip -vlnv libro-fpga:libro:arbitro_axi:1.0 arbitro_0

# Connect aclk and aresetn to zynq_pl_clk0
connect_bd_net [get_bd_pins zynq/pl_clk0] [get_bd_pins arbitro_0/aclk]
connect_bd_net [get_bd_pins reset/peripheral_aresetn] [get_bd_pins arbitro_0/aresetn]

# Connect S_AXI of GPIO to SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio gpio
set_property -dict [list CONFIG.C_S00_AXI_DATA_WIDTH {32} CONFIG.C_GPIO_WIDTH {8}] $gpio

connect_bd_intf_net [get_bd_intf_pins sc/S00_AXI] [get_bd_intf_pins gpio/S_AXI]
connect_bd_net [get_bd_pins arbitro_0/s_req] [get_bd_pins gpio/S00 GPIO_1_O]
connect_bd_net [get_bd_pins arbitro_0/gnt] [get_bd_pins gpio/S00 GPIO_2_I]

# Validate design
validate_bd_design

save_bd_design
