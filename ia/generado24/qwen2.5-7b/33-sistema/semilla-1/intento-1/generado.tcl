set_param general.maxThreads 4

create_project projeto KV260 -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/mediana_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/sobel_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0.xci

set_property -dict [list CONFIG.C_S_AXI_TUSER_WIDTH {1} CONFIG.C_M_AXIS_TUSER_WIDTH {1}] [get_ips libro_fpga_libro_captura_dvp_axi_0]
set_property -dict [list CONFIG.C_S_AXI_TUSER_WIDTH {1} CONFIG.C_M_AXIS_TUSER_WIDTH {1}] [get_ips libro_fpga_libro_mediana_axi_0]
set_property -dict [list CONFIG.C_S_AXIS_TUSER_WIDTH {1} CONFIG.C_M_AXIS_TUSER_WIDTH {1}] [get_ips libro_fpga_libro_sobel_axi_0]
set_property -dict [list CONFIG.C_S_AXIS_TUSER_WIDTH {1} CONFIG.C_M_AXIS_TUSER_WIDTH {1}] [get_ips libro_fpga_libro_centroide_axi_0]

create_bd_design KV260
current_bd_design KV260

# Create Clocks and Reset
create_bd_pin {pclk pclk_aresetn}
set_property -dict [list CONFIG.FREQ_HZ {24000000}] [get_bd_pins pclk]
create_bd_cell -type ip -vlnv xilinx.com:ip:clock_gen clk_gen_pclk
connect_bd_net [get_bd_pins clk_gen_pclk/CLOCK_0] [get_bd_pins pclk]
set_property -dict [list CONFIG.ASSOCIATED_RESET {pclk_aresetn}] [get_bd_pins pclk]

create_bd_pin {aclk aresetn}
create_bd_cell -type ip -vlnv xilinx.com:ip:clock_gen clk_gen_aclk
connect_bd_net [get_bd_pins clk_gen_aclk/CLOCK_0] [get_bd_pins aclk]
set_property -dict [list CONFIG.ASSOCIATED_RESET {aresetn}] [get_bd_pins aclk]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect sc
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] [get_bd_cells sc]
apply_bd_automation -rule xilinx.com:bd_rule:proc_sys -config {make_external 0 master fixed_cmplt 0 slv_reg_base auto_slv_reg 0 m_axi_data_width 32} [get_bd_intf_pins sc/S_AXI]
set_property -dict [list CONFIG.ASSOCIATED_RESET {pl_ps_resetn}] [get_bd_pins pl_ps_resetn]

# Create IP Instances
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi:1.0 captura_dvp_axi_0
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/mediana_axi:1.0 mediana_axi_0
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/sobel_axi:1.0 sobel_axi_0
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/centroide_axi:1.0 centroide_axi_0

# Connect IPs and AXI SmartConnect
connect_bd_intf_net [get_bd_intf_pins captura_dvp_axi_0/M_AXIS] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_0 -mode Single
set_property -dict [list IS_ACLK_ASYNC {1} C_S_AXIS_TDATA_WIDTH {8}] [get_bd_cells axis_data_fifo_0]
connect_bd_net [get_bd_pins pclk] [get_bd_pins axis_data_fifo_0/S_AXIS_ACLK]
connect_bd_net [get_bd_pins pl_clk0] [get_bd_pins axis_data_fifo_0/M_AXIS_ACLK]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_0/M_AXIS] [get_bd_intf_pins mediana_axi_0/S_AXIS_X]

connect_bd_intf_net [get_bd_intf_pins mediana_axi_0/M_AXIS_Y] [get_bd_intf_pins sobel_axi_0/S_AXIS_X]
connect_bd_intf_net [get_bd_intf_pins sobel_axi_0/M_AXIS_Y] [get_bd_intf_pins centroide_axi_0/S_AXIS_X]

connect_bd_net [get_bd_pins sc/M_AXI_HPM0_FPD] [get_bd_pins centroide_axi_0/s_axi]
set_property -dict [list CONFIG.ASSOCIATED_RESET {pl_ps_resetn}] [get_bd_pins pl_ps_resetn]

# Connect interrupts
create_bd_pin {pl_ps_irq0}
connect_bd_net [get_bd_pins sc/pl_ps_irq0] [get_bd_pins centroide_axi_0/irq]

# Make external ports and validate design
make_bd_intf_pins_external [get_bd_intf_pins pclk]
make_bd_intf_pins_external [get_bd_intf_pins aclk]
make_bd_intf_pins_external [get_bd_intf_pins pl_clk0]
make_bd_pins_external [get_bd_pins sc/pl_ps_resetn]
make_bd_pins_external [get_bd_pins sc/pl_ps_irq0]

validate_bd_design

# Assign addresses and validate design
assign_bd_address [get_bd_addr_segs {sc/M_AXI_HPM0_FPD}]
validate_bd_design

puts "Design created, validated and mapped to M_AXI_HPM0_FPD."
