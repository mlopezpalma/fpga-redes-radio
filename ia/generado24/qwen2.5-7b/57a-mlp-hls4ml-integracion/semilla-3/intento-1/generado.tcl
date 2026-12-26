set_param general.maxThreads 4
create_project kv260_digital_system kv260_digital_system -part xck26-sfvc784-2LV-c
add_files [glob ip/*] -norecurse
update_compile_order -fileset sources_1

# Create Zynq UltraPS sub-system with preset for KV260 board
create_bd_design "zynq_ultra_ps_e_0"
set_propertypreset/zynq_ultra_ps_e/kv260_som kv260_som [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.PCW_USE_M_AXI_HPM0_FPD {1} CONFIG.PCW_M_AXI_HPM0_FPD_ADDR_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_port -dir O -type rst pl_reset_out
create_bd_port -dir O -type clk pl_clk0
set_property CONFIG.C_CLK_FREQ.VALUE_SRC USER [get_bd_ports pl_clk0]
set_property CONFIG.C_CLK_FREQ {100} [get_bd_ports pl_clk0]
create_bd_pin -dir O -from 3 -to 0 interrupt pl_ps_irq0

# Create proc_sys_reset and SmartConnect IP
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 axi_interconnect_0

# Add MLPerf IP
create_ip -name mlp_hls4ml_axi -version 1.0 -vendor libro-fpga.libro -library mlpxil -module_name mlp_hls4ml_axi_0
set_property -dict [list CONFIG.S_AXIS_X_WIDTH {320} CONFIG.M_AXIS_Z_WIDTH {216}] [get_ips mlp_hls4ml_axi_0]
create_bd_cell -model mlp_hls4ml_axi_0 -instance_name mlp_hls4ml_axi_0

# Add axi_dma IP
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {64} CONFIG.M_AXIS_MM2S_DATA_WIDTH {64}] [get_ips axi_dma_0]
create_bd_cell -model axi_dma_0 -instance_name axi_dma_0

# Add axis_dwidth_converter IPs
create_ip -name axis_dwidth_converter -version 1.1 -vendor xilinx.com -library ip -module_name axis_dwidth_converter_x27_to_8_0
set_property -dict [list CONFIG.DATA_WIDTH {320} CONFIG.CONVERTED_DATA_WIDTH {216}] [get_ips axis_dwidth_converter_x27_to_8_0]
create_bd_cell -model axis_dwidth_converter_x27_to_8_0 -instance_name axis_dwidth_converter_x27_to_8_0

create_ip -name axis_dwidth_converter -version 1.1 -vendor xilinx.com -library ip -module_name axis_dwidth_converter_x40_to_8_0
set_property -dict [list CONFIG.DATA_WIDTH {320} CONFIG.CONVERTED_DATA_WIDTH {64}] [get_ips axis_dwidth_converter_x40_to_8_0]
create_bd_cell -model axis_dwidth_converter_x40_to_8_0 -instance_name axis_dwidth_converter_x40_to_8_0

# Connect IPs and ports
connect_bd_net [get_ports pl_reset_out] [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_sys]
connect_bd_net [get_ports pl_clk0] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_ports pl_ps_irq0] [get_bd_pins axi_interconnect_0/S00_AXI_P]

# Connect M_AXI_HPM0_FPD to AXI Interconnect
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S01_AXI]

# Connect MLPerf IP to DMA IPs and Interconnect
connect_bd_intf_net [get_bd_intf_pins mlp_hls4ml_axi_0/s_axis_x] [get_bd_intf_pins axis_dwidth_converter_x27_to_8_0/din]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_converter_x27_to_8_0/dout] [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins mlp_hls4ml_axi_0/m_axis_z] [get_bd_intf_pins axis_dwidth_converter_x40_to_8_0/din]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_converter_x40_to_8_0/dout] [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM]

# Connect DMA IPs to Interconnect
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axi_interconnect_0/S00_AXI]

# Connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_bd_port -dir O -from 31 -to 0 interrupt_out
set_property CONFIG.NUM_PORTS {4} [get_bd_cells xlconcat_0]
connect_bd_net [get_ports pl_ps_irq0] [get_bd_pins xlconcat_0/in0]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_0/in1]
connect_bd_net [get_bd_pins mlp_hls4ml_axi_0/axi_int] [get_bd_pins xlconcat_0/in2]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/interrupt_f] [get_bd_pins xlconcat_0/in3]
connect_bd_net [get_bd_pins xlconcat_0/out] [get_bd_pins axi_interconnect_0/interrupt_a]

validate_bd_design
