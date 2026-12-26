set_param general.maxThreads 4

source [lindex $argv 0]
set projDir [lindex $argv 1]

create_project kv260_proj ${projDir} -part xck26-sfvc784-2LV-c

# Add IPs
read_ip [file join [file dirname [info script]] libro-fpga/libro/uart_axi_1.0.srcs/sources_1/ip/uart_axi]
read_ip [file join [file dirname [info script]] libro-fpga/libro/crc_axi_1.0.srcs/sources_1/ip/crc_axi]

# Create design
create_bd_design kv260_design

# Add UART IP
set uart_instance [create_bd_cell -type ip -vlnv xilinx.com:ip:uartlite:3.0 uart_axi]
set_property -dict [list CONFIG.C_BAUDRATE {115200}] $uart_instance
connect_bd_net [get_bd_pins uart_axi/aclk] [get_bd_pins [get_bd_cells kv260_design]/pl_clk0]
connect_bd_net [get_bd_pins uart_axi/aresetn] [get_bd_pins [get_bd_cells kv260_design]/peripheral_aresetn]

# Add CRC IP
set crc_instance [create_bd_cell -type ip -vlnv xilinx.com:ip:crc32:2.0 crc_axi]
connect_bd_net [get_bd_pins crc_axi/aclk] [get_bd_pins [get_bd_cells kv260_design]/pl_clk0]
connect_bd_net [get_bd_pins crc_axi/aresetn] [get_bd_pins [get_bd_cells kv260_design]/peripheral_aresetn]

# Connect UART to CRC
connect_bd_intf_net -intfnet [get_bd_intf_nets s_axis_x0_m0_0] -master [get_bd_intf_pins uart_axi/s_axis_tx]
connect_bd_intf_net -intfnet [get_bd_intf_nets m_axis_rx0_s0_0] -slave [get_bd_intf_pins crc_axi/s_axis]

# Connect PS interrupt
create_bd_pin -dir O -from 0 -to 0 pl_ps_irq0
connect_bd_net [get_bd_pins uart_axi/irq] [get_bd_pins pl_ps_irq0]

# Create Zynq UltraPS E
set zynq_instance [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e]
set_property -dict [list CONFIG.PSU_VERSION {1.0}] $zynq_instance
apply_bd_automation -rule xilinx.com:bd_templ:processor:1.0 -config { Master "M_AXI_HPM0_FPD" } $zynq_instance

# Connect M_AXI_HPM0_FPD to AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect
set_property -dict [list CONFIG.NUM_MI {4}] $axi_interconnect
connect_bd_intf_net -intfnet [get_bd_intf_nets M00_M_AXI] -master [get_bd_cells zynq_ultra_ps_e]
connect_bd_intf_net -intfnet [get_bd_intf_nets S00_AXI] -slave [get_bd_pins axi_interconnect/S00_AXI]

# Connect UART and CRC to AXI SmartConnect
connect_bd_intf_net -intfnet [get_bd_intf_nets M01_M_AXI] -master [get_bd_cells uart_axi]
connect_bd_intf_net -intfnet [get_bd_intf_nets M02_M_AXI] -master [get_bd_cells crc_axi]

# Connect AXI SmartConnect to Zynq
connect_bd_intf_net -intfnet [get_bd_intf_nets S01_AXI] -slave [get_bd_pins zynq_ultra_ps_e/FCLK_CLK0]
connect_bd_intf_net -intfnet [get_bd_intf_nets S02_AXI] -slave [get_bd_pins zynq_ultra_ps_e/PL_RESET]

# Assign addresses
assign_bd_address [get_bd_addr_segs [get_bd_cells uart_axi] /uart_axi/m_axi]
assign_bd_address [get_bd_addr_segs [get_bd_cells crc_axi] /crc_axi/m_axi]

# Make external ports and validate design
make_bd_intf_pins_external [get_bd_intf_nets S01_AXI]
make_bd_intf_pins_external [get_bd_intf_nets S02_AXI]
validate_bd_design

# Export IP to project
set_property -dict [list IP_FILE_SET {kv260_proj.srcs/sources_1/ip}] $uart_instance
set_property -dict [list IP_FILE_SET {kv260_proj.srcs/sources_1/ip}] $crc_instance
