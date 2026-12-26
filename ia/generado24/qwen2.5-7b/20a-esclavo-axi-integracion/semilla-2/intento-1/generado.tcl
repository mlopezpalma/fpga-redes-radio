set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
read_xdc kv260.xdc

create_bd_design "kv260_dsgn"

# Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property apply_board_preset true [get_bd_cells zynq_ultra_ps_e_0]
set clock_period 10 [get_property CONFIG.CCLK_PERIOD of [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]]
set_property CONFIG.PSU_VERSION "2.3" [get_bd_cells zynq_ultra_ps_e_0]

# M_AXI_HPM0_FPD
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 axi_periph_aclk

# AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_0
set_property S00_ACLK_SRC_SEL {pl_clk0} [get_bd_pins sc_0/S00_ACLK]
set_property S00_ARESETN_SRC_SEL {pl_resetn0} [get_bd_pins sc_0/S00_ARESETN]

# Memory AXI4 IP
create_ip -name mem_axi4_axi -version 1.0 -vendor libro-fpga.libro -library ip -module_name mem_axi4_axi_0
set_property S00_ACLK_SRC_SEL {pl_clk0} [get_bd_pins mem_axi4_axi_0/S00_ACLK]
set_property S00_ARESETN_SRC_SEL {pl_resetn0} [get_bd_pins mem_axi4_axi_0/S00_ARESETN]

# AXI DMA
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property S_AXIS_S2MM_TDATA_SRC {s_axi_HP0_FPD} [get_bd_pins axi_dma_0/S_AXIS_S2MM_TDATA]
set_property M_AXI_S2MM_ACLK_SRC_SEL {pl_clk0} [get_bd_pins axi_dma_0/M_AXI_S2MM_ACLK]

# Connections
connect_bd_intf_net -intf_net axi_periph_aclk [get_bd_intf_ports axi_periph_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net sc_0_M00_AXI [get_bd_intf_pins sc_0/M00_AXI] [get_bd_pins mem_axi4_axi_0/S00_AXI]
connect_bd_intf_net -intf_net axi_dma_0_S_AXIS_S2MM_TDATA [get_bd_pins axi_dma_0/S_AXIS_S2MM_TDATA] [get_bd_pins sc_0/M01_AXI/araddr]

# Validate BD Design
validate_bd_design

# Assign addresses and save the design
assign_bd_address
save_bd_design
