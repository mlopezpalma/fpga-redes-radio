# Set the project parameters and define ip_dir variable
set_param general.maxThreads 4
create_project kv260_design kv260_design -part xck26-sfvc784-2LV-c

# Define the path to IP repository (adjust this path if necessary)
set ip_dir /path/to/your/ip/repo

# Add board preset and Zynq UltraPS E configuration
read_xdc [file join $ip_dir kv260_som.xdc]
apply_board_preset kv260_som.prest

# Create Zynq UltraPS E instance
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION "2.1" CONFIG.VCK260_SOM "true"] [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI Interconnect for PS to PL communication
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Create Media Exp IP instance and connect it to the Zynq UltraPS E
create_ip -name media_exp_axi -version 1.0 -vendor libro-fpga.libro -library ip -module_name media_exp_axi_0
set_property -dict [list CONFIG.S_AXI {zynq_ultra_ps_e_0/S_AXILITE_HP}] [get_ips media_exp_axi_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/AXI4Master_0]

# Create AXI DMA instance
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_MM2S_TDATA_WIDTH {32} CONFIG.M_AXIS_S2MM_TDATA_WIDTH {32}] [get_ips axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXIL_HP] [get_bd_intf_pins axi_dma_0/S_AXI_HP0]

# Connect AXI DMA to SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_0
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins sc_0/AXI4Master_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins sc_0/AXI4Slave_0]

# Connect AXI DMA interrupts to PL interrupt
create_bd_pin -dir O -type ap_interrupta pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/pl_bmp] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_pin [get_bd_pins xlconcat_0/Out] [get_bd_pins pl_ps_irq0]

# Connect PS to PL clock and reset
set_property clock_name pl_clk0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
set_property clock_domain /pl_clk0 [get_bd_intf_pins axi_interconnect_0/aclk]
create_bd_pin -dir O -type rst pl_resetn
create_bd_pin -dir I -type clk pl_clk0
create_bd_pin -dir O -type rst pl_resetn
set_property -dict [list CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {pl_resetn}] [get_bd_cells zynq_ultra_ps_e_0]

# Validate the design
validate_bd_design

# Assign addresses and validate again
assign_bd_address
validate_bd_design
