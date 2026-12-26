set_param general.maxThreads 4
create_project -force kv260_system kv260_system -part xck26-sfvc784-2LV-c

# Read IP cores from the provided repository path
read_ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/mediana_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/sobel_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0.xci

update_compile_order -fileset sources_1

create_bd_design kv260_system

# Create clock and reset signals
create_bd_pin {pclk pclk_aresetn aclk aresetn}
create_bd_pin {pl_clk0 pl_ps_irq0}

# IP instances
set captura_dvp [get_bd_cells [get_bd_pins -of_objects [get_bd_cells captura_dvp_axi_1] -filter name==s_axi_aclk]]
set mediana [get_bd_cells [get_bd_pins -of_objects [get_bd_cells mediana_axi_1] -filter name==s_axi_aclk]]
set sobel [get_bd_cells [get_bd_pins -of_objects [get_bd_cells sobel_axi_1] -filter name==s_axi_aclk]]
set centroide [get_bd_cells [get_bd_pins -of_objects [get_bd_cells centroide_axi_1] -filter name==s_axi_aclk]]

# Connect clocks and resets
connect_bd_net [get_bd_pins pclk] [get_bd_pins captura_dvp/s_axi_aclk]
connect_bd_net [get_bd_pins pclk_aresetn] [get_bd_pins captura_dvp/s_axi_aresetn]
connect_bd_net [get_bd_pins aclk] [get_bd_pins mediana/s_axi_aclk]
connect_bd_net [get_bd_pins aclk] [get_bd_pins sobel/s_axi_aclk]
connect_bd_net [get_bd_pins aclk] [get_bd_pins centroide/s_axi_aclk]

# Connect data flows
create_bd_intf_net -mode Master -m0_axis -vlnv xilinx.com:ip:axi_data_fifo:2.1 -name axis_data_fifo -module_name axis_data_fifo
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo/M_AXIS] [get_bd_intf_pins mediana/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo/S_AXIS] [get_bd_intf_pins captura_dvp/m_axis_y]

create_bd_intf_net -mode Slave -vlnv xilinx.com:ip:axi_data_fifo:2.1 -name axis_data_fifo_1 -module_name axis_data_fifo_1
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_1/M_AXIS] [get_bd_intf_pins sobel/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_1/S_AXIS] [get_bd_intf_pins mediana/m_axis_y]

create_bd_intf_net -mode Slave -vlnv xilinx.com:ip:axi_data_fifo:2.1 -name axis_data_fifo_2 -module_name axis_data_fifo_2
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_2/M_AXIS] [get_bd_intf_pins centroide/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_2/S_AXIS] [get_bd_intf_pins sobel/m_axis_y]

# Connect interrupts
connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins centroide/irq]

# Processor System
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION "2" CONFIG.NUM_MI {1}] [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {make_external 1 master_apm "Auto" auto_address_granularity "8" add_address_range {} }  [get_bd_cells zynq_ultra_ps_e_0]
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 -name M_AXI_HPM0_FPD -module_name M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins M_AXI_HPM0_FPD]
create_bd_pin -dir O -from 31 -to 0 {pl_clk0}
create_bd_pin -dir O -name pl_resetn0
connect_bd_net [get_bd_pins pl_clk0] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins pl_resetn0] [get_bd_pins zynq_ultra_ps_e_0/pl_reset0]

# Connect IP to Processor System
connect_bd_intf_net [get_bd_intf_pins captura_dvp/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
connect_bd_intf_net [get_bd_intf_pins mediana/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
connect_bd_intf_net [get_bd_intf_pins sobel/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
connect_bd_intf_net [get_bd_intf_pins centroide/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]

# Connect AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {4} CONFIG.NUM_MI {1}] [get_bd_cells axi_interconnect_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 -name S_AXI_ACP -module_name S_AXI_ACP
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins S_AXI_ACP]

# Make external ports and validate design
make_bd_intf_pins_external [get_bd_intf_pins axis_data_fifo/m_axis]
make_bd_intf_pins_external [get_bd_intf_pins axis_data_fifo_1/m_axis]
make_bd_intf_pins_external [get_bd_intf_pins axis_data_fifo_2/m_axis]
make_bd_pin_external [get_bd_pins pl_clk0]
make_bd_pin_external [get_bd_pins pclk]
make_bd_pin_external [get_bd_pins aclk]
make_bd_pin_external [get_bd_pins pclk_aresetn]
make_bd_pin_external [get_bd_pins aresetn]

validate_bd_design

puts "Design created and validated successfully."
