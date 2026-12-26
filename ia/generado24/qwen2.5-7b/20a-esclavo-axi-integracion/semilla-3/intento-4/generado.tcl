set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]

# Create Zynq UltraPS E core
create_ip -name zynq_ultra_ps_e -version 3.5 -vendor xilinx.com -library ip -module_name zynq_ultra_ps_e

# Set properties for Zynq UltraPS E core
set_property -dict [list CONFIG.PSU_VERSION {2.6} CONFIG.ZYNQ_DEVICE {zcu106}] [get_ips zynq_ultra_ps_e]

# Create AXI SmartConnect IP for interconnect
create_ip -name axi_interconnect -version 2.1 -vendor xilinx.com -library ip -module_name sc
set_property CONFIG.NUM_MI 1 [get_ips sc]
set_property CONFIG.NUM_SI 1 [get_ips sc]
set_property CONFIG.S MASTER [get_ports {s_sc}]
set_property CONFIG.M {M00=SLV} [get_ports {m_sc}]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins sc/S00_AXI]

# Create AXI Memory IP
create_ip -name axi_vip -version 1.2 -vendor xilinx.com -library ip -module_name mem_axi4_axi
set_property CONFIG.AXI_PROTOCOL AXI4 [get_ips mem_axi4_axi]
set_property CONFIG.BASE_ADDR 0x00000000 [get_ips mem_axi4_axi]
set_property CONFIG.HIGH_ADDR 0xFFFFFFFF [get_ips mem_axi4_axi]
connect_bd_intf_net -intf_net s_sc [get_bd_intf_pins sc/S00_AXI] [get_bd_intf_pins mem_axi4_axi/s_axi]

# Create AXI DMA IP
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma
set_property CONFIG.TDEST_WIDTH 2 [get_ips axi_dma]
connect_bd_intf_net -intf_net m_sc [get_ports {m_axi}] [get_bd_intf_pins axi_dma/M_AXI_MM2S]
connect_bd_intf_net -intf_net s_sc [get_ports {s_axi}] [get_bd_intf_pins axi_dma/S_AXI_CONTROL]

# Connect AXI DMA to memory and S_AXI_HP0_FPD
connect_bd_addr -address 0x43c00000 -bus m_sc -slaver axi_dma/M2S_ABus -master mem_axi4_axi/axi_aw
connect_bd_addr -address 0x43c01000 -bus s_sc -slaver axi_dma/S_AXI_HP0_FPD -master mem_axi4_axi/axi_ar

# Validate BD design and assign addresses
validate_bd_design
assign_bd_address
