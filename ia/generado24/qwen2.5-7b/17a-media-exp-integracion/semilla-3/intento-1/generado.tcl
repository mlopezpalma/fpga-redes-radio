set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# Create Zynq Ultra PS E block
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

# Configure M_AXI_HPM0_FPD interface
set_property -dict [list CONFIG.ACLK "pl_clk0"] [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect IP for connecting to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI 1 CONFIG.NUM_MI 3] [get_bd_cells axi_interconnect_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axi_interconnect_0/S00_AXI]

# Create Media Expansion IP
create_bd_cell -type ip -vlnv ${ip_dir}/libro-fpga:libro:media_exp_axi:1.0 media_exp_axi_0
set_property -dict [list CONFIG.S_AXI_ADDR_WIDTH 32] [get_bd_cells media_exp_axi_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins media_exp_axi_0/aclk]
create_bd_pin -dir O -type rst aresetn
set_property -dict [list CONFIG.ARESETN_POLARITY 1] [get_bd_cells media_exp_axi_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins media_exp_axi_0/aresetn]

# Create AXI DMA IP without Scatter-Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_MM2S_TDATA_NUM_BYTES {4} CONFIG.M_AXIS_S2MM_TDATA_NUM_BYTES {4}] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_interconnect_0/S01_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM] [get_bd_intf_pins axi_interconnect_0/S02_AXI]

# Connect S_AXI_HP0_FPD to DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_1
set_property -dict [list CONFIG.NUM_SI 3 CONFIG.NUM_MI 1] [get_bd_cells axi_interconnect_1]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_1/aclk]
create_bd_pin -dir O -type rst aresetn
set_property -dict [list CONFIG.ARESETN_POLARITY 1] [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins axi_dma_0/aresetn]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_interconnect_1/M00_AXI]

# Connect interrupts from DMA to pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS 2] [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pin [get_bd_intf_pins xlconcat_0/In0]]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pin [get_bd_intf_pins xlconcat_0/In1]]

# Validate BD Design
apply_bd_automation -rule xilinx.com:bd_templating:addr_map:1.0 [get_bd_addr_segs /axi_dma_0/M_AXI_MM2S]
apply_bd_automation -rule xilinx.com:bd_templating:addr_map:1.0 [get_bd_addr_segs /axi_dma_0/M_AXI_S2MM]
validate_bd_design
