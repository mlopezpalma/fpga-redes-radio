set_param general.maxThreads 4
create_project kv260_digital_system . -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Zynq Ultra PS with preset
create_bd_design "zynq_ultra_ps_e_0"
set_property CONFIG.PkgVersion 1 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PllLockedPin {PLLLK} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.FPGAInterconnectRouter {CFX} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.APUInst {ZYNQMP_APU} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSUVersion 16 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.FPGAInterconnectRouter {CFX} [get_bd_cells zynq_ultra_ps_e_0]

# AXI Interconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 interconnect_0
set_property -dict [list CONFIG.NUM_MI 3 CONFIG.NUM_SI 4] [get_bd_cells interconnect_0]
create_bd_port -dir O -from 31 -to 0 M_AXI_HPM0_FPD
create_bd_port -dir I -from 31 -to 0 S_AXI_HP0_FPD

# PL_CLK0 and PS IRQ0
set_property CONFIG.FREQ_HZ 100000000 [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir O -name pl_clk0 [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir O -name pl_ps_irq0 [get_bd_cells zynq_ultra_ps_e_0]

# Proc Sys Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset

# SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_interconnect
set_property -dict [list CONFIG.NUM_SI 3 CONFIG.NUM_MI 2] [get_bd_cells sc_interconnect]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_GP0] [get_bd_pins interconnect_0/S00_AXI]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_GP1] [get_bd_pins sc_interconnect/axi4s_s00_axil_aw]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_GP2] [get_bd_pins sc_interconnect/axi4s_m00_axil_ar]

# MAC Double AXI IP
create_bd_cell -type ip -vlnv libro-fpga:libro:mac_doble_axi:1.0 mac_double_axi_0
set_property CONFIG.S_AXIS_TDATA_WIDTH 24 [get_bd_cells mac_double_axi_0]
set_property CONFIG.M_AXIS_Y_WIDTH 16 [get_bd_cells mac_double_axi_0]
connect_bd_net [get_bd_pins sc_interconnect/axi4s_m00_aw] [get_bd_pins mac_double_axi_0/S_AXIS_TDATA]
connect_bd_net [get_bd_pins mac_double_axi_0/M_AXIS_Y] [get_bd_pins sc_interconnect/axi4s_s10_ar]

# Axis Subset Converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.0 axis_subset_converter_0
set_property CONFIG.TDATA_WIDTH 3 [get_bd_cells axis_subset_converter_0]
connect_bd_net [get_bd_pins mac_double_axi_0/S_AXIS_TUSER] [get_bd_pins axis_subset_converter_0/TUSER]
connect_bd_net [get_bd_pins axis_subset_converter_0/M_AXIS_TDATA] [get_bd_pins sc_interconnect/axi4s_m10_ar]

# DMA IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:6.2 axi_dma_0
set_property CONFIG.SIMPLEBURST 1 [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axi_dma_0/S_AXI_LITE]
connect_bd_net [get_bd_pins mac_double_axi_0/S_AXIS_TDATA] [get_bd_pins axi_dma_0/M_AXI_MM2S]

# MM2S and S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.0 axis_subset_converter_mm2s_0
set_property CONFIG.TDATA_WIDTH 3 [get_bd_cells axis_subset_converter_mm2s_0]
connect_bd_net [get_bd_pins axi_dma_0/S_AXIS_MM2S] [get_bd_pins axis_subset_converter_mm2s_0/TDATA]
connect_bd_net [get_bd_pins axis_subset_converter_mm2s_0/M_AXIS_TUSER] [get_bd_pins sc_interconnect/axi4s_m10_aw]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.0 axis_subset_converter_s2mm_0
set_property CONFIG.TDATA_WIDTH 3 [get_bd_cells axis_subset_converter_s2mm_0]
connect_bd_net [get_bd_pins sc_interconnect/axi4s_s10_ar] [get_bd_pins axis_subset_converter_s2mm_0/TDATA]
connect_bd_net [get_bd_pins axis_subset_converter_s2mm_0/M_AXIS_TUSER] [get_bd_pins axi_dma_0/S_AXIS_S2MM]

# MM2S and S2MM AXI Interconnect Connections
connect_bd_net [get_bd_pins sc_interconnect/axi4s_m10_ar] [get_bd_pins axis_subset_converter_mm2s_0/TUSER]
connect_bd_net [get_bd_pins axi_dma_0/M_AXI_S2MM] [get_bd_cells sc_interconnect]/M01_AW

# Interrupt Handling
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_0
set_property CONFIG.NUM_PORTS 34 [get_bd_cells xl_concat_0]
connect_bd_net [get_bd_pins sc_interconnect/axi4s_s10_ar] [get_bd_pin [get_bd_pins xl_concat_0/dout(33)]]
connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins xl_concat_0/in0]

# Assign and Validate BD Design
assign_bd_address -offset 0x00000000 -range 4194304 -mode Discrete [get_bd_addr_segs {sc_interconnect/S_AXI_HP0_FPD }]
validate_bd_design

# IP Validation with ip_vivado.py
puts "Validating BD Design..."
exec ./tools/ip_vivado.py validate_bd_design
