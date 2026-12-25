package require -exact vivado 2024.2

# Set parameters
set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# Create Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

# Create M_AXI_HPM0_FPD and connect to Zynq UltraPS E
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 axi_periph_intc_m0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_periph_intc_0
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_periph_intc_0/S00_AXI]

# Create AXI SmartConnect and connect to Processor System
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 smart_connect_0
set_property -dict [list CONFIG.NUM_MI {8} CONFIG.SILICON_ROOT_DIR {{/ip_dir}}] [get_bd_cells smart_connect_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins smart_connect_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_bn] [get_bd_pins smart_connect_0/aresetn]

# Create IP Book:Libro:Ganancia_AXI and connect to SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:ganancia_axi:1.0 ganancia_axi_0
connect_bd_intf_net [get_bd_intf_pins smart_connect_0/S02_AXI] [get_bd_intf_pins ganancia_axi_0/s_axi]

# Create AXI DMA and connect to SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.SIMPLE_DMA_REQUEST {true} CONFIG.M_AXI_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins smart_connect_0/S05_AXI] [get_bd_intf_pins axi_dma_0/S_AXI_HP0_FPD]

# Create MM2S and S2MM connections
create_bd_port -dir O -from 15 -to 0 s_axis_x
create_bd_port -dir I -from 15 -to 0 m_axis_y
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_ports s_axis_x]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM] [get_bd_intf_ports m_axis_y]

# Create Scatter-Gather masters
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_sg:4.1 sg_mm2s
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_sg:4.1 sg_s2mm
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/MM2S_MSTR] [get_bd_intf_pins sg_mm2s/S_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S2MM_MSTR] [get_bd_intf_pins sg_s2mm/S_AXI]

# Connect Scatter-Gather masters to SmartConnect
connect_bd_intf_net [get_bd_intf_pins smart_connect_0/S06_AXI] [get_bd_intf_pins sg_mm2s/M_AXI]
connect_bd_intf_net [get_bd_intf_pins smart_connect_0/S07_AXI] [get_bd_intf_pins sg_s2mm/M_AXI]

# Connect interrupts
create_bd_port -dir O pl_ps_irq0
set_property -dict [list CONFIG.INTERRUPT_PRESENT {1}] [get_bd_cells sg_mm2s]
set_property -dict [list CONFIG.INTERRUPT_PRESENT {1}] [get_bd_cells sg_s2mm]
connect_bd_net [get_bd_pins sg_mm2s/mm2s_introut] [get_bd_ports pl_ps_irq0]
connect_bd_net [get_bd_pins sg_s2mm/s2mm_introut] [get_bd_ports pl_ps_irq0]

# Validate BD design
assign_bd_address
validate_bd_design
