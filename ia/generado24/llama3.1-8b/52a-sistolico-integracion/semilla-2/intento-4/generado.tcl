# Crear un nuevo proyecto
create_project -name zynq_ultra_ps_e -force

# Establecer el número máximo de hilos a 4
set_param general.maxThreads 4

# Seleccionar la versión específica de Vivado
set_property vivado_version {2024.2} [current_project]

# Crear el bloque zynq_ultra_ps_e con el preset de la placa
create_bd_design -name zynq_ultra_ps_e
create_bd_intf_pin -board_part xilinx.com:kv260_som:part0:1.4 -pin pl_ps_irq0 [get_bd_cells zynq_ultra_ps_e]
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.pl_clk0 {100.000000}] [get_bd_cells zynq_ultra_ps_e]

# Crear el bloque proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:interface:proc_sys_reset_rtl:1.0 proc_sys_reset

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins proc_sys_reset/S_AXI]

# Crear el bloque smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1.12 smartconnect_0

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_intf_pins smartconnect_0/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins smartconnect_0/M01_AXI] [get_bd_intf_pins libro_fpga:sistolico_axi_0/s_axis_ab]

# Crear el bloque libro-fpga:libro:sistolico_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:sistolico_axi:1.0 sistolico_axi_0

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins smartconnect_0/M01_AXI] [get_bd_intf_pins sistolico_axi_0/s_axis_ab]
connect_bd_intf_net [get_bd_intf_pins sistolico_axi_0/m_axis_c] [get_bd_intf_pins axis_dwidth_converter_0/S_AXIS]

# Crear el bloque axi_dma
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.1.14 axi_dma_0

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins sistolico_axi_0/s_axis_ab] [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_converter_0/M_AXIS] [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM]

# Crear el bloque axis_dwidth_converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1.12 axis_dwidth_converter_0

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins sistolico_axi_0/m_axis_c] [get_bd_intf_pins axis_dwidth_converter_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_converter_0/M_AXIS] [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM]

# Crear el bloque smartconnect de datos
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1.12 smartconnect_1

# Conectar los bloques
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins smartconnect_1/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins smartconnect_1/M01_AXI] [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD]

# Crear el bloque xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.14 xlconcat_0

# Conectar los bloques
connect_bd_net [get_bd_pins proc_sys_reset/IRQ] [get_bd_pins xlconcat_0/I_TREADY]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/mm2s_introut] [get_bd_intf_pins xlconcat_0/I_TVALID]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s2mm_introut] [get_bd_intf_pins xlconcat_0/I_TVALID]
connect_bd_intf_net [get_bd_intf_pins sistolico_axi_0/irq] [get_bd_intf_pins xlconcat_0/I_TVALID]

# Conectar el bloque xlconcat al PS
connect_bd_net [get_bd_pins xlconcat_0/O] [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0]

# Asignar direcciones a los bloques
assign_bd_address -interface axi -offset 0x00000000 [get_bd_cells proc_sys_reset]
assign_bd_address -interface axi -offset 0x02000000 [get_bd_cells smartconnect_0]
assign_bd_address -interface axi -offset 0x04000000 [get_bd_cells smartconnect_1]

# Validar el diseño
validate_bd_design -design zynq_ultra_ps_e -name {No Errors, No Warnings}
