set_param general.maxThreads 4
create_project kv260_design kv260_design -part xck26-sfvc784-2LV-c

# Create Zynq UltraPS E (version 3.5)
create_bd_design "kv260_design"

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

# Set clock and reset for PS
set_property -dict [list CONFIG.FPGA_CK_IO {LOW} CONFIG.PSU_VERSION {1.4}] [get_bd_cells zynq_ultra_ps_e_0]
set clk_100MHz [create_bd_port -dir O -type clk pl_clk0]
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0
set_property -dict [list CONFIG.PRIMITIVE {PLL} CONFIG.CLK_IN1_SOURCE {Differential_clock_capacitive_load} CONFIG.USE_LOCKED {1} CONFIG.CENTER_CLOCK_FREQ_MHZ {100}] [get_bd_cells clk_wiz_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins clk_wiz_0/clk_in1]
set_property C_CLK_FEEDBACK_SRC {{X {2} Y {3}}} [get_bd_cells clk_wiz_0]
connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_ports pl_clk0]

# Create AXI SmartConnect for GANANCIA_AXI
create_bd_cell -type ip -vlnv libro-fpga:libro:ganancia_axi:1.0 ganancia_axi_0
set_property -dict [list CONFIG.S_AXI {ps}] [get_bd_cells ganancia_axi_0]
set_property C_S_AXI_ADDR_WIDTH 32 [get_bd_cells ganancia_axi_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins ganancia_axi_0/aclk]
create_bd_port -dir O -type rst pl_resetn
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property C_EXT_RST_WIDTH 18 [get_bd_cells proc_sys_reset_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins proc_sys_reset_0/slowest_sync_out]
connect_bd_net [get_bd_pins ganancia_axi_0/aresetn] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES {2} CONFIG.S_AXIS_MM2S_TDATA_WIDTH {16}] [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
create_bd_port -dir O -type rst axi_dma_resetn
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_dma
set_property C_EXT_RST_WIDTH 18 [get_bd_cells proc_sys_reset_dma]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins proc_sys_reset_dma/slowest_sync_out]
connect_bd_net [get_bd_pins axi_dma_0/aresetn] [get_bd_pins proc_sys_reset_dma/peripheral_aresetn]

# Connect DMA to SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_hp0
set_property C_NUM_SI 1 [get_bd_cells axi_interconnect_hp0]
set_property C_NUM_MI 2 [get_bd_cells axi_interconnect_hp0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_hp0/s00_aclk]
create_bd_port -dir O -type rst axi_interconnect_resetn
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_interconnect
set_property C_EXT_RST_WIDTH 18 [get_bd_cells proc_sys_reset_interconnect]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins proc_sys_reset_interconnect/slowest_sync_out]
connect_bd_net [get_bd_pins axi_interconnect_hp0/aresetn] [get_bd_pins proc_sys_reset_interconnect/peripheral_aresetn]

# Connect DMA to SmartConnect
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXI_HP0_FPD] -master [get_bd_intf_pins axi_interconnect_hp0/S00_AXI]
connect_bd_intf_net -intfnet [get_bd_intf_nets M_AXIS_MM2S] -slave [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXIS_S2MM] -master [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# Connect DMA interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_intr
set_property C_IN_WIDTH {3} [get_bd_cells xlconcat_intr]
connect_bd_net [get_bd_pins axi_dma_0/mm2s_introut] [get_bd_pins xlconcat_intr/In0]
connect_bd_net [get_bd_pins axi_dma_0/s2mm_introut] [get_bd_pins xlconcat_intr/In1]
connect_bd_net [get_bd_pins xlconcat_intr/out] [get_bd_ports pl_ps_irq0]

# Assign addresses and validate design
apply_bd_address -type normal -address_width 32 -range 64K -offset 0x40000000 [get_bd_addr_segs {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD}]
validate_bd_design

save_bd_design
