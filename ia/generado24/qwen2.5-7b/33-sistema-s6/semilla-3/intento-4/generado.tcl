set_param general.maxThreads 4

# Define paths and variables
set ip_repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Create project
create_project kv260_system ${project_dir} -part xck26-sfvc784-2LV-c

# Add IP repositories (assuming standard paths for IPs)
read_ip /path/to/libro-fpga/libro/captura_dvp_axi/1.0
read_ip /path/to/libro-fpga/libro/ecualizacion_axi/1.0
read_ip /path/to/libro-fpga/libro/convolucion_axi/1.0
read_ip /path/to/libro-fpga/libro/morfologia_axi/1.0
read_ip /path/to/libro-fpga/libro/centroide_axi/1.0

# Create design
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# Create clock and reset
create_clock -name pl_clk0 -period 10 -waveform {0 5} [get_ports pclk]
create_reset -name sys_rst -active_high -design_reset_name aresetn [get_ports aresetn]

# Create AXI SmartConnect IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Set properties for AXI Interconnect
set_property C_NUM_SI 4 [get_bd_cells axi_interconnect_0]
set_property C_NUM_MI 3 [get_bd_cells axi_interconnect_0]

# Create connections for each IP
create_bd_intf_net -name s_axi_captura_dvp -clock {pl_clk0} -direction Master [get_bd_cells captura_dvp_axi_0] [get_bd_pins axi_interconnect_0/M00_S_AXI]
create_bd_intf_net -name m_axis_y_captura_dvp -clock {pclk} -direction Slave [get_bd_cells captura_dvp_axi_0] [get_bd_pins axi_interconnect_0/S00_M_AXIS]
create_bd_intf_net -name s_axis_ecualizacion -clock {pl_clk0} -direction Master [get_bd_cells ecualizacion_axi_0] [get_bd_pins axi_interconnect_0/M01_S_ASIX]
create_bd_intf_net -name m_axis_y_ecualizacion -clock {pclk} -direction Slave [get_bd_cells ecualizacion_axi_0] [get_bd_pins axi_interconnect_0/S01_M_AXIS]
create_bd_intf_net -name s_axis_convolucion -clock {pl_clk0} -direction Master [get_bd_cells convolucion_axi_0] [get_bd_pins axi_interconnect_0/M02_S_ASIX]
create_bd_intf_net -name m_axis_y_convolucion -clock {pclk} -direction Slave [get_bd_cells convolucion_axi_0] [get_bd_pins axi_interconnect_0/S02_M_AXIS]
create_bd_intf_net -name s_axis_morfologia1 -clock {pl_clk0} -direction Master [get_bd_cells morfologia_axi_0] [get_bd_pins axi_interconnect_0/M03_S_ASIX]
create_bd_intf_net -name m_axis_y_morfologia1 -clock {pclk} -direction Slave [get_bd_cells morfologia_axi_0] [get_bd_pins axi_interconnect_0/S03_M_AXIS]
create_bd_intf_net -name s_axis_morfologia2 -clock {pl_clk0} -direction Master [get_bd_cells morfologia_axi_1] [get_bd_pins axi_interconnect_0/M04_S_ASIX]
create_bd_intf_net -name m_axis_y_morfologia2 -clock {pclk} -direction Slave [get_bd_cells morfologia_axi_1] [get_bd_pins axi_interconnect_0/S04_M_AXIS]
create_bd_intf_net -name s_axis_centroide -clock {pl_clk0} -direction Master [get_bd_cells centroide_axi_0] [get_bd_pins axi_interconnect_0/M05_S_ASIX]

# Create AXI Data FIFO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_0
set_property C_TDATA_NUM_BYTES 1 [get_bd_cells axis_data_fifo_0]
set_property C_USE_ADV_FEATURES 2 [get_bd_cells axis_data_fifo_0]
set_property C_FAMILY {sfvc784} [get_bd_cells axis_data_fifo_0]
set_property C_USER_CASCADE_WIDTH 16 [get_bd_cells axis_data_fifo_0]
create_bd_intf_net -name s_axis_aclk -direction Master [get_bd_cells axis_data_fifo_0] [get_bd_pins pclk]
create_bd_intf_net -name m_axis_aclk -direction Slave [get_bd_cells axis_data_fifo_0] [get_bd_pins pl_clk0]

# Connect AXI Data FIFO to IPs
connect_bd_intf_net -intf_net s_axi_captura_dvp [get_bd_intf_pins captura_dvp_axi_0/S_AXI] [get_bd_intf_pins axis_data_fifo_0/ACLK]
connect_bd_intf_net -intf_net m_axis_y_captura_dvp [get_bd_intf_pins axis_data_fifo_0/M_AXIS] [get_bd_intf_pins ecualizacion_axi_0/S_AXIS]

# Connect interrupts
create_bd_pin -dir O -from 1 -to 0 interrupt0
create_bd_pin -dir O -from 1 -to 0 interrupt1
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_instance xlconcat_0/inst [get_bd_pins interrupt0]
add_instance xlconcat_0/inst0 [get_bd_pins interrupt1]
connect_bd_intf_net -intf_net pl_ps_irq0 [get_bd_pins xlconcat_0/IRQ_out] [get_bd_pins axi_interconnect_0/SIR]

# Create AXI SmartConnect external interface
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 axi_interconnect_0/M00_AXI
set_property -dict [list CONFIG.PROTOCOL {AXI4LITE} CONFIG.ACLK_FREQ_HZ 100000000] [get_bd_intf_pins axi_interconnect_0/M00_AXI]

# Create Processor System and connect to AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION 1 [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule {xil_default_uni_converter} -config {s_axi {Master Auto } m_axi {Slave Auto}} [get_bd_intf_pins axi_interconnect_0/M00_AXI]

# Create external interfaces
make_bd_intf_pins_external -intf_net axi_interconnect_0_M00_AXI [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI]
make_bd_pin_external -name pclk

# Validate design
validate_bd_design

# Assign addresses and generate bitstream
assign_bd_address [get_bd_addr_segs {axi_interconnect_0/M00_AXI} 0x40000000]
generate_target all [get_files [get_property NAME [get_bd_cells axi_interconnect_0]]]

# Close project
close_project
