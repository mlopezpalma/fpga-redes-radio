set_param general.maxThreads 4
create_project kv260_digital_system kv260_digital_system -part xck26-sfvc784-2LV-c
add_files [glob tools/ip_vivado.py]
update_compile_order -fileset sim_1

# Create Zynq UltraPS Subsystem with preset for KV260 board
create_bd_design "zynq_ultra_ps_subsys"
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_fileset]
apply_board_preset [current_fileset]

# Create clock and interrupt
create_bd_cell -type ip -vlnv xillinux.com:processing_system7:5.5 zynq_ultra_ps_subsys_processing_system7_0
set_property CONFIG.PCW_PL100_I2C0_PERIPHERAL {Disable} [get_bd_cells zynq_ultra_ps_subsys_processing_system7_0]
set_property CONFIG.PCW_FPGA1_PERiph_clk0 {pl_clk0} [get_bd_cells zynq_ultra_ps_subsys_processing_system7_0]
set_property CONFIG.PCW_FPGA1_PERIPH_RTS0 {pl_reset_0} [get_bd_cells zynq_ultra_ps_subsys_processing_system7_0]

create_bd_pin -dir O -type clk pl_clk0
create_bd_pin -dir O -type rst pl_reset_0
create_bd_pin -dir O -type interrupt pl_ps_irq0

# Create AXI Interconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 zynq_ultra_ps_subsys_processing_system7_0_axi_periph

# Connect M_AXI_HPM0_FPD to proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 zynq_ultra_ps_subsys_processing_system7_0_rst_0
connect_bd_net [get_bd_pins zynq_ultra_ps_subsys_processing_system7_0_axi_periph/M_AXI_HPM0_FPD] [get_bd_pins zynq_ultra_ps_subsys_processing_system7_0_rst_0/slowest_sync_out]

# Create MLP HLS4ML IP
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_hls4ml_axi:1.0 mlp_hls4ml_axi
set_property CONFIG.s_axis_x_width 320 [get_bd_cells mlp_hls4ml_axi]
set_property CONFIG.m_axis_z_width 216 [get_bd_cells mlp_hls4ml_axi]

# Create AXI DMA IP without Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_mm2s
set_property CONFIG.M_AXI_ADDR_WIDTH 32 [get_bd_cells axi_dma_mm2s]
set_property CONFIG.S_AXIS_TDATA_WIDTH 64 [get_bd_cells axi_dma_mm2s]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_s2mm
set_property CONFIG.M_AXI_ADDR_WIDTH 32 [get_bd_cells axi_dma_s2mm]
set_property CONFIG.S_AXIS_TDATA_WIDTH 64 [get_bd_cells axi_dma_s2mm]

# Create axis_dwidth_converter IP for s_axis_x and m_axis_z
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 axi_dma_mm2s_axi_x_converter
set_property CONFIG.S_AXIS_TDATA_WIDTH 320 [get_bd_cells axi_dma_mm2s_axi_x_converter]
set_property CONFIG.M_AXIS_TDATA_WIDTH 40 [get_bd_cells axi_dma_mm2s_axi_x_converter]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 axi_dma_s2mm_axi_z_converter
set_property CONFIG.S_AXIS_TDATA_WIDTH 27 [get_bd_cells axi_dma_s2mm_axi_z_converter]
set_property CONFIG.M_AXIS_TDATA_WIDTH 8 [get_bd_cells axi_dma_s2mm_axi_z_converter]

# Connect s_axis_x to mlp_hls4ml_axi and m_axis_z to axi_dma_mm2s
connect_bd_intf_net -intf_net s_axis_x [get_bd_intf_pins mlp_hls4ml_axi/s_axis_x] [get_bd_intf_pins axi_dma_mm2s_s00_AXIS]
connect_bd_intf_net -intf_net m_axis_z [get_bd_intf_pins mlp_hls4ml_axi/m_axis_z] [get_bd_intf_pins axi_dma_mm2s_m01_AXIS]

# Connect MM2S and S2MM to S_AXI_HP0_FPD
connect_bd_intf_net -intf_net M_AXI_MM2S [get_bd_intf_pins zynq_ultra_ps_subsys_processing_system7_0_axi_periph/S_AXI_HP0] [get_bd_intf_pins axi_dma_mm2s/M_AXI]
connect_bd_intf_net -intf_net M_AXI_S2MM [get_bd_intf_pins zynq_ultra_ps_subsys_processing_system7_0_axi_periph/S_AXI_HP0] [get_bd_intf_pins axi_dma_s2mm/M_AXI]

# Create xlconcat for interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_irq
add_instance xlconcat_irq_in0 [create_bd_port -dir O -from 31 -to 0 xlconcat_irq_in0]
connect_bd_net [get_bd_pins zynq_ultra_ps_subsys_processing_system7_0_axi_periph/IRQ] [get_bd_pins xlconcat_irq/x0_in0]
add_instance xlconcat_irq_in1 [create_bd_port -dir O -from 31 -to 0 xlconcat_irq_in1]
connect_bd_net [get_bd_pins axi_dma_mm2s/interrupt] [get_bd_pins xlconcat_irq/x1_in0]

# Connect xlconcat output to pl_ps_irq0
connect_bd_net [get_bd_pins zynq_ultra_ps_subsys_processing_system7_0_rst_0/peripheral_aresetn] [get_bd_pins xlconcat_irq/concat_out]
connect_bd_net [get_bd_pins xlconcat_irq/concat_out] [get_bd_pin pl_ps_irq0]

# Validate BD design
validate_bd_design

# Run ip_vivado.py to validate the IP
source tools/ip_vivado.py
