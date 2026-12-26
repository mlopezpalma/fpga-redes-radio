set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set project_dir [lindex $argv 1]

create_project kv260_system ${project_dir} -part xck26-sfvc784-2LV-c

read_ip ${ip_repo}/libro-fpga/libro/captura_dvp_axi/1.0
read_ip ${ip_repo}/libro-fpga/libro/mediana_axi/1.0
read_ip ${ip_repo}/libro-fpga/libro/sobel_axi/1.0
read_ip ${ip_repo}/libro-fpga/libro/centroide_axi/1.0

update_compile_order -fileset sources_1

create_bd_design kv260_design

# Create and configure IP instances
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_data_fifo:4.3 axi_data_fifo_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0

# Set properties for the Zynq Ultra PS E
set_property -dict [list CONFIG.PSU_VERSION "2.1" CONFIG.PSU_TTC_CLK_ENABLE "false"] [get_bd_cells zynq_ultra_ps_e_0]

# Create interface connections and AXI SmartConnect
make_bd_intf_pins_external [get_bd_intf_nets m0_axis]
make_bd_intf_pins_external [get_bd_intf_nets s0_axis]
make_bd_intf_pins_external [get_bd_intf_nets s1_axis]
make_bd_intf_pins_external [get_bd_intf_nets s2_axis]
make_bd_intf_pins_external [get_bd_intf_nets s3_axis]

# Create and connect conduit signals
create_bd_pin -dir O -type ap_axis aclk
create_bd_pin -dir O -type ap_axis pclk
create_bd_pin -dir O -type ap_axis pclk_aresetn
create_bd_pin -dir I -type ap_axis vsync
create_bd_pin -dir I -type ap_axis href
create_bd_pin -dir IO -type ap_axis d [list 7:0]
create_bd_pin -dir I -type ap_axis irq

# Create and connect IP instances
connect_bd_intf_net [get_bd_intf_pins captura_dvp_axi_0/s_axi] [get_bd_intf_pins axi_data_fifo_0/s_axis]
connect_bd_intf_net [get_bd_intf_pins axi_data_fifo_0/m_axis] [get_bd_intf_pins mediana_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins mediana_axi_0/m_axis_y] [get_bd_intf_pins sobel_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins sobel_axi_0/m_axis_y] [get_bd_intf_pins centroide_axi_0/s_axis_x]
connect_bd_pin [get_bd_pins axi_data_fifo_0/aclk] [get_bd_pins pclk]
connect_bd_pin [get_bd_pins axi_data_fifo_0/aresetn] [get_bd_pins pclk_aresetn]
connect_bd_pin [get_bd_pins mediana_axi_0/aclk] [get_bd_pins sc_0/CLK_A]
connect_bd_pin [get_bd_pins mediana_axi_0/aresetn] [get_bd_pins ps_reset_0/peripheral_reset]
connect_bd_pin [get_bd_pins sobel_axi_0/aclk] [get_bd_pins sc_0/CLK_B]
connect_bd_pin [get_bd_pins sobel_axi_0/aresetn] [get_bd_pins ps_reset_0/peripheral_reset]
connect_bd_pin [get_bd_pins centroide_axi_0/aclk] [get_bd_pins sc_0/ACLK]
connect_bd_pin [get_bd_pins centroide_axi_0/aresetn] [get_bd_pins ps_reset_0/peripheral_reset]
connect_bd_pin [get_bd_pins centroide_axi_0/m_axis_res] [get_bd_pins sc_0/S00_AXIS]
connect_bd_pin [get_bd_pins sc_0/M00_AXIS] [get_bd_intf_pins m0_axis]
connect_bd_pin [get_bd_pins ps_reset_0/peripheral_aresetn] [get_bd_pins sc_0/ACLK_ARESETN]

# Connect interrupts
connect_bd_signal [get_bd_pins ps_reset_0/pl_ps_irq0] [get_bd_pins centroide_axi_0/irq]

# Configure AXI SmartConnect and Zynq Ultra PS E
set_property -dict [list CONFIG.NUM_MI 1 CONFIG.S00_AXI_DATA_WIDTH 32 CONFIG.ACLK_HPM 100000000] [get_bd_cells sc_0]
set_property -dict [list CONFIG.PSU_M_AXI_HPM_FPD {M_AXI_HPM0_FPD}] [get_bd_cells zynq_ultra_ps_e_0]

# Connect M_AXI_HPM0_FPD to IP instances
assign_bd_address [get_bd_addr_segs [get_bd_addr_spaces sc_0/S00_AXIS] -offset 0x40000000 -size 16384 -tag auto]
assign_bd_address [get_bd_addr_segs [get_bd_addr_spaces captura_dvp_axi_0/s_axi] -offset 0x40000000 -size 16384 -tag auto]
assign_bd_address [get_bd_addr_segs [get_bd_addr_spaces mediana_axi_0/s_axi] -offset 0x40000000 -size 16384 -tag auto]
assign_bd_address [get_bd_addr_segs [get_bd_addr_spaces sobel_axi_0/s_axi] -offset 0x40000000 -size 16384 -tag auto]
assign_bd_address [get_bd_addr_segs [get_bd_addr_spaces centroide_axi_0/s_axi] -offset 0x40000000 -size 16384 -tag auto]

# Validate the design
validate_bd_design

puts "Design created and validated successfully."
