set_param general.maxThreads 4

# Crear el proyecto con la extensión .xpr
create_project kv260_ip_project [file join [lindex $argv 1] "kv260_ip_project"] -part xck26-sfvc784-2LV-c

# Abrir el proyecto recién creado
open_project [file join [lindex $argv 1] "kv260_ip_project.xpr"]

# Agregar IPs desde el repositorio proporcionado
set lib_path [lindex $argv 0]
add_ip -lib_path $lib_path [get_files -all -filter {FILE_TYPE == IP && SOURCE_FILE_NAME == "uart_axi_1_0"] ] uart_axi_1_0
add_ip -lib_path $lib_path [get_files -all -filter {FILE_TYPE == IP && SOURCE_FILE_NAME == "crc_axi_1_0"] ] crc_axi_1_0

# Crear y configurar bloques
set_bd_name [current_bd_instance .]
set aclk [create_bd_pin {aclk}]
set aresetn [create_bd_pin {aresetn}]

# UART IP configuration
create_bd_cell -type ip -vlnv $lib_path:libro:fpga:uart_axi:1.0 uart_axi_1_0
connect_bd_net [get_bd_pins aclk] [get_bd_pins uart_axi_1_0/s_axi_aclk]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins uart_axi_1_0/s_axi_aresetn]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.irq {pl_ps_irq0}] [get_bd_cells uart_axi_1_0]

# CRC IP configuration
create_bd_cell -type ip -vlnv $lib_path:libro:fpga:crc_axi:1.0 crc_axi_1_0
connect_bd_net [get_bd_pins aclk] [get_bd_pins crc_axi_1_0/s_axi_aclk]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins crc_axi_1_0/s_axi_aresetn]

# Connect UART to CRC
connect_bd_intf_net -intf_net s_axis_x [get_bd_intf_pins uart_axi_1_0/s_axis_tx] [get_bd_intf_pins crc_axi_1_0/s_axis_x]

# Connect AXI SmartConnect and M_AXI_HPM0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect axi_interconnect_0
set_property -dict [list CONFIG.NUM_MI 2] [get_bd_cells axi_interconnect_0]
connect_bd_net [get_bd_pins aclk] [get_bd_pins axi_interconnect_0/s_axi_aclk]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins axi_interconnect_0/s_axi_aresetn]

# Connect UART to AXI SmartConnect
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 m_axis_uart
connect_bd_intf_net [get_bd_intf_pins uart_axi_1_0/m_axis_rx] [get_bd_intf_net m_axis_uart]

# Connect CRC to AXI SmartConnect
create_bd_intf_net -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axis_crc
connect_bd_intf_net [get_bd_intf_pins crc_axi_1_0/s_axi] [get_bd_intf_net s_axis_crc]

# Connect AXI SmartConnect to M_AXI_HPM0_FPD
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 m_axi_hpm0_fpd
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXIS] [get_bd_intf_net m_axis_uart]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_S_AXI] [get_bd_intf_net s_axis_crc]
assign_bd_address [get_bd_intf_pins axi_interconnect_0/M00_AXIS]
assign_bd_address [get_bd_intf_pins axi_interconnect_0/M01_S_AXI]

# Connect AXI SmartConnect to Processor System
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION {1.4} CONFIG.PROCESSOR {zynq_ultra_ps_e_0}] [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {has_debug false has_glbl_reset true has_sys_console false has_sys_id false has_timer false} [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_net [get_bd_pins aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n]

# Connect AXI SmartConnect to ZYNQ
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 m_axi_zynq
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_net m_axi_zynq]

# External connections
make_bd_intf_pins_external [get_bd_intf_net m_axis_uart]
set_property FREQ_HZ 125000000 [get_bd_intf_net m_axis_uart]
make_bd_pins_external [get_bd_pins uart_axi_1_0/txd]
make_bd_pins_external [get_bd_pins crc_axi_1_0/rxd]

# Validate design
validate_bd_design

close_project
