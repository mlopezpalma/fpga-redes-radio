set_param general.maxThreads 4
create_project -force kv260_digital_system kv260_digital_system -part xck26-sfvc784-2LV-c
read_xdc kv260_som.xdc

# Zynq Ultra PS E with board preset
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
create_bd_design "zynq_ultra_ps_e_0"
set_property -dict [list CONFIG.PSU_VERSION STRING 1.4] [get_bd_cells zynq_ultra_ps_e_0]
set_property C_M_AXI_HPM0_FPD_ADDR_WIDTH 32 [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
set_property CONFIG.PSU_PLCLK_A 100 [get_bd_cells zynq_ultra_ps_e_0]

# PS Reset and SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 axi_sc

# IP Libro FPGA MLP_AXI (64-bit s_axis_img; 40-bit m_axis_c)
create_ip -name mlp_axi -version 1.0 -vendor libro.fpga.ip -library ip -module_name mlp_axi
set_property -dict [list CONFIG.s_axis_img_WIDTH.VALUE_SRC USER CONFIG.m_axis_c_WIDTH.VALUE_SRC USER] [get_ips mlp_axi]
set_property CONFIG.s_axis_img_WIDTH.VALUE 64 [get_ips mlp_axi]
set_property CONFIG.m_axis_c_WIDTH.VALUE 40 [get_ips mlp_axi]

# AXI DMA
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma
set_property -dict [list CONFIG.S_AXIS_MM2S_TDATA_NUM_BYTES {8} CONFIG.M_AXIS_S2MM_TDATA_NUM_BYTES {8}] [get_ips axi_dma]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter
connect_bd_intf_net [get_bd_intf_pins mlp_axi/m_axis_c] [get_bd_intf_pins axis_subset_converter/s_axis]
connect_bd_intf_net [get_bd_intf_pins axis_subset_converter/m_axis] [get_bd_intf_pins axi_dma/s2mm_axis]

# Connect DMA to M_AXI interfaces
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_mm2s
set_property C_S00_AXI_ADDR_WIDTH 32 [get_bd_cells sc_mm2s]
create_bd_intf_net -mode Master -name M_AXI_MM2S [get_bd_intf_pins axi_dma/M_AXI_MM2S]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins sc_mm2s/S00_AXI]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_s2mm
set_property C_S00_AXI_ADDR_WIDTH 32 [get_bd_cells sc_s2mm]
create_bd_intf_net -mode Master -name M_AXI_S2MM [get_bd_intf_pins axi_dma/M_AXI_S2MM]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins sc_s2mm/S00_AXI]

# Connect DMA interrupts and IRQ
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat
add_concat_port S00 [get_bd_intf_pins axi_dma/mm2s_introut]
add_concat_port S01 [get_bd_intf_pins axi_dma/s2mm_introut]
add_concat_port S02 [get_bd_intf_pins mlp_axi/irq]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_intf_pins xlconcat/Dout]

# Assign addresses and validate design
assign_bd_address -offset 0x41000000 -range 0x20000000 -mode Discrete [get_bd_addr_segs {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD }]
validate_bd_design

# JUDGE validation
source /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/qwen2.5-7b/53a-mlp-mnist-integracion/s2-k3/kv260_som.xdc
