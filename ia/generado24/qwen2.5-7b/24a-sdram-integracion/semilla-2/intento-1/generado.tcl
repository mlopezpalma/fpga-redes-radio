set_param general.maxThreads 4
create_project kv260_dsgn . -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# Create Zynq UltraPS E
create_ip -name zynq_ultra_ps_e -version 3.5 -dir ip_dir -module_name zynq_ultra_ps_e
set_property -dict [list CONFIG.PSU_USE "{TRUE}" CONFIG.PSU_INIT_MODE "0x1" CONFIG.PSU_CLK2_DIVIDE_BY {2}] [get_ips zynq_ultra_ps_e]
apply_board_preset zynq_ultra_ps_e

# Create AXI SmartConnect IP
create_ip -name axi_interconnect_v2_1 -version 2.0 -module_name smart_connect
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.NUM_SI {1}] [get_ips smart_connect]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_pins axi_interconnect/S_00_AXI]

# Create SDRAM IP
create_ip -name libro_fpga -version 1.0 -module_name sdram_axi
set_property -dict [list CONFIG.S_AXI_ADDR_WIDTH {32} CONFIG.ACLK_FREQ_HZ {100000000}] [get_ips sdram_axi]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_clk0] [get_bd_pins sdram_axi/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_reset_b] [get_bd_pins sdram_axi/aresetn]

# Connect SDRAM to AXI Interconnect
connect_bd_intf_net [get_bd_intf_pins smart_connect/S_01_AXI] [get_bd_intf_pins sdram_axi/m_axi]

# Create External Ports for Pet and Lec
create_bd_port -dir O s_axis_pet
create_bd_port -dir O m_axis_lec
set_property -dict [list CONFIG.DATA_WIDTH {64} CONFIG.TLAST_DISABLE {1}] [get_bd_ports s_axis_pet]
connect_bd_intf_net [get_bd_intf_pins smart_connect/M_00_AXI] [get_bd_intf_pins s_axis_pet]

# Create External SDRAM Ports
create_bd_port -dir I sd_dq_i
create_bd_port -dir O sd_dq_o
create_bd_port -dir O sd_dq_oe

# Connect IRQ to PL PS IRQ0
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0] [get_bd_pins sdram_axi/pl_ps_irq0]

# Assign addresses and validate design
assign_bd_address
validate_bd_design
