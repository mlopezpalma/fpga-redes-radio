set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]

# Create Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

# Create M_AXI_HPM0_FPD with 32-bit width
create_bd_port -dir O -from 31 -to 0 M_AXI_HPM0_FPD_ADDR
create_bd_port -dir O -from 3 -to 0 M_AXI_HPM0_FPD_BE
create_bd_port -dir O -from 31 -to 0 M_AXI_HPM0_FPD_WDATA
create_bd_port -dir O -from 3 -to 0 M_AXI_HPM0_FPD_WSTRB
create_bd_port -dir I -from 31 -to 0 M_AXI_HPM0_FPD_RDATA
create_bd_port -dir I -from 1 -to 0 M_AXI_HPM0_FPD_ARREADY
create_bd_port -dir O -from 1 -to 0 M_AXI_HPM0_FPD_AWVALID
create_bd_port -dir I -from 1 -to 0 M_AXI_HPM0_FPD_WVALID
create_bd_port -dir I -from 1 -to 0 M_AXI_HPM0_FPD_BREADY
create_bd_port -dir I -from 1 -to 0 M_AXI_HPM0_FPD_ARVALID
create_bd_port -dir O -from 1 -to 0 M_AXI_HPM0_FPD_RVALID
create_bd_port -dir O -from 1 -to 0 M_AXI_HPM0_FPD_AWREADY
create_bd_port -dir I -from 1 -to 0 M_AXI_HPM0_FPD_ARREADY

# Set clock and reset for Zynq
set_property CONFIG.PSU__CLOCK_FREQ {100000000} [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir O -from 0 -to 0 pl_clk0

# Create AXI SmartConnect for BookFPGA:libro:conmutador_axi
create_bd_cell -type ip -vlnv libro-fpga:libro:conmutador_axi:1.0 axi_switch_0
set_property CONFIG.S_AXI_ADDR_WIDTH 32 [get_bd_cells axi_switch_0]
set_property CONFIG.ACLK_FREQ_HZ {100000000} [get_bd_cells axi_switch_0]
set_property CONFIG.ARESETN_SRC PS
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_switch_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins axi_switch_0/aresetn]

# Create AXI DMA instances
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property CONFIG.M_AXI_ADDR_WIDTH 32 [get_bd_cells axi_dma_0]
set_property CONFIG.M_AXIS_TDATA_WIDTH 16 [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins axi_dma_0/s_axi_aresetn]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_1
set_property CONFIG.M_AXI_ADDR_WIDTH 32 [get_bd_cells axi_dma_1]
set_property CONFIG.M_AXIS_TDATA_WIDTH 16 [get_bd_cells axi_dma_1]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_1/s_axi_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins axi_dma_1/s_axi_aresetn]

# Connect DMA instances to SmartConnect
connect_bd_intf_net -intf_net s_axis_x0 [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_switch_0/S00_AXI]
connect_bd_intf_net -intf_net s_axis_x1 [get_bd_intf_pins axi_dma_1/M_AXIS_MM2S] [get_bd_intf_pins axi_switch_0/S01_AXI]

# Connect SmartConnect to DMA instances
connect_bd_intf_net -intf_net m_axis_y0 [get_bd_intf_pins axi_switch_0/M00_AXI] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
connect_bd_intf_net -intf_net m_axis_y1 [get_bd_intf_pins axi_switch_0/M01_AXI] [get_bd_intf_pins axi_dma_1/S_AXIS_S2MM]

# Connect DMA instances to external pins
create_bd_pin -dir I -from 3 -to 0 s_axis_x2
create_bd_pin -dir I -from 3 -to 0 s_axis_x3

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_0/M_AXIS_S2MM_TCLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_1/M_AXIS_S2MM_TCLK]

# Create SmartConnect for DMA masters
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property S_AXI_HP0_ADDR_WIDTH 32 [get_bd_cells axi_interconnect_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_0/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins axi_interconnect_0/ARESETN]

# Connect DMA masters to SmartConnect
connect_bd_intf_net -intf_net S_AXI_HP0_FPD [get_bd_intf_pins axi_interconnect_0/S_AXI_HP0] [get_bd_intf_pins axi_dma_0/M_AXI]
connect_bd_intf_net -intf_net S_AXI_HP1_FPD [get_bd_intf_pins axi_interconnect_0/S_AXI_HP1] [get_bd_intf_pins axi_dma_1/M_AXI]

# Create xlconcat for DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property C_INDATA_WIDTH 32 [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_pins axi_dma_0/irq] [get_bd_pin [get_bd_intf_pins xlconcat_0/DIN[0]]]
connect_bd_net [get_bd_pins axi_dma_1/irq] [get_bd_pin [get_bd_intf_pins xlconcat_0/DIN[1]]]

# Connect concat interrupt to Zynq
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pin [get_bd_intf_pins xlconcat_0/ dout]]

# Assign addresses and validate design
assign_bd_address -offset 0x40000000 -range 8M -type memmory [get_bd_addr_segs {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD }]
validate_bd_design
