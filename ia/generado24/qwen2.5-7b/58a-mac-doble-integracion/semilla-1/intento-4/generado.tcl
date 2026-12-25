set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project my_project . -part xck26-sfvc784-2LV-c

# Agregar la IP KV260
add_files -norecurse board_part.xsa

# Zynq UltraPS E con preset de placa
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0

set_property CONFIG.PSU_VERSION "KV260" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_Platform "xilinx.com:kria:kv260_som:1.4" [get_bd_cells zynq_ultra_ps_e_0]

# Configurar M_AXI_HPM0_FPD a 32 bits
set_property CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH {32} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# PL clock a 100 MHz y PS IRQ0
create_bd_pin -dir O -type clk pl_clk0
set_property CONFIG.C_CLK_FREQ {100000000} [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
create_bd_pin -dir O -type rst pl_reset0
create_bd_pin -dir O -type interrupt pl_ps_irq0

# Proc_sys_reset para PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# SmartConnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 smart_connect_0

set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins smart_connect_0/S00_AXILihn]
set_property S_AXI_ARESETN [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_intf_pins smart_connect_0/S00_AXILihn]

# IP: libro-fpga:libro:mac_doble_axi:1.0
create_ip -name mac_doble_axi -version 1.0 -vendor livro.com -library livro -module_name mac_doble_axi_0

set_property S_AXIS_TRIIihn [get_bd_intf_pins smart_connect_0/M00_AXILihn] [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]
set_property M_AXIS_Yihn [get_bd_intf_pins smart_connect_0/S01_AXILihn] [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y]

# AXI DMA sin Scatter Gather
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0

set_property M_AXI_MM2S_ADDR_WIDTH {32} [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
set_property S_AXIS_MM2S_TDATA_NUM_BYTES {4} [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]

# MM2S: AXI DMA a s_axis_trio
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_mm2s

set_property S_AXIS_TDATA_WIDTH {24} [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]
set_property M_AXIS_TDATA_WIDTH {32} [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]

connect_bd_intf_net -intfnet [get_bd_intf_nets s_axis_trio_to_mm2s_converter] -source [get_bd_intf_pins axis_subset_converter_mm2s/M_AXIS] -destination [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO]

# S2MM: m_axis_y a AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_s2mm

set_property S_AXIS_TDATA_WIDTH {16} [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y]
set_property M_AXIS_TDATA_WIDTH {32} [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

connect_bd_intf_net -intfnet [get_bd_intf_nets s2mm_converter_to_dma] -source [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y] -destination [get_bd_intf_pins axis_subset_converter_s2mm/M_AXIS]

# Conectar M_AXI_MM2S y M_AXI_S2MM a S_AXI_HP0_FPD
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Interrupciones a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

add_interconnect -from [get_bd_pins mac_doble_axi_0/interrupt] -to [get_bd_pins axi_dma_0/interrupt]

set_property C_NUM_PORTS {2} [get_bd_cells xlconcat_0]
set_property C_IN_WIDTH {1} [get_bd_cells xlconcat_0]
connect_bd_intf_net -intfnet [get_bd_intf_nets interrupt_to_xlconcat] -source [get_bd_pins axi_dma_0/interrupt] -destination [get_bd_pins xlconcat_0/In0]

set_property S_AXIS_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_intf_pins xlconcat_0/dout]
connect_bd_net -net interrupt_to_pl_ps_irq0 [get_bd_pins xlconcat_0/dout] [get_bd_pin pl_ps_irq0]

# Asignar direcciones de memoria
assign_bd_address

# Validar diseño de bloque
validate_bd_design

# Ejecutar ip_vivado.py para validar el diseño con las IPs empaquetadas
exec tools/ip_vivado.py validate_bd_design
