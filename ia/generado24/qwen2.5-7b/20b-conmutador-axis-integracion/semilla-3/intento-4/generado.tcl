set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0
set_property CONFIG.PSU_USE 1 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_CLK_FREQ {100000000} [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect for PS to IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {4}] [get_bd_cells axi_interconnect_0]
create_bd_pin -dir O -type axi -from 3 -to 0 s_axi
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_GP0] [get_bd_pins axi_interconnect_0/S00_AXI]

# Create Book-FPGA:Libro:Conmutador_Axi IP
create_ip -name libro_fpga_conmutador_axi -version 1.0 -vendor libro.fpga.com -library ip -module_name axi_switch_0
set_property -dict [list CONFIG.S AXI {axi_interconnect_0/S01_AXI}] [get_ips axi_switch_0]
create_bd_pin -dir O -type axi aclk
create_bd_pin -dir O -type rst aresetn
set_bd_pins [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] aclk
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] aresetn

# Create AXI DMA IPs
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {32} CONFIG.S2MM_DATA_WIDTH {32}] [get_ips dma_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 dma_1
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {32} CONFIG.S2MM_DATA_WIDTH {32}] [get_ips dma_1]

# Connect AXI DMA to SmartConnect
connect_bd_intf_net -intf_net s_axis_x0 [get_bd_intf_pins axi_switch_0/M_AXIS_S00] [get_bd_intf_pins dma_0/mm2s_s_AXIS]
connect_bd_intf_net -intf_net s_axis_x1 [get_bd_intf_pins axi_switch_0/M_AXIS_S01] [get_bd_intf_pins dma_1/mm2s_s_AXIS]
connect_bd_intf_net -intf_net m_axis_y0 [get_bd_intf_pins axi_switch_0/S_AXIS_M00] [get_bd_intf_pins dma_0/s2mm_m_AXIS]
connect_bd_intf_net -intf_net m_axis_y1 [get_bd_intf_pins axi_switch_0/S_AXIS_M01] [get_bd_intf_pins dma_1/s2mm_m_AXIS]

# Connect Axi DMA S_AXI_HP to SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_dma_0
set_property -dict [list CONFIG.NUM_SI {4} CONFIG.NUM_MI {1}] [get_bd_cells axi_interconnect_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0] [get_bd_pins axi_interconnect_dma_0/M00_AXIS_ASI]
create_bd_pin -dir O -type axi aclk_hp
set_bd_pins [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] aclk_hp

# Connect Axi DMA interrupts to PL interrupt
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_irq_0
add_concat_port in0 [get_bd_pins dma_0/irq]
add_concat_port in1 [get_bd_intf_pins dma_1/irq]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_irq_0/dout]

# Connect external ports
create_bd_pin -dir I -type axi s_axis_x2
create_bd_pin -dir I -type axi s_axis_x3

# Open block design and validate the design
open_bd_design
validate_bd_design
