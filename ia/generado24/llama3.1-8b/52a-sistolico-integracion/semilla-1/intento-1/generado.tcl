# Configuración general
set_param general.maxThreads 4

# Crear bloque zynq_ultra_ps_e con preset de la placa
create_bd_design -name zynq_ultra_ps_e_0 -part xck26-sfvc784-2LV-c
set_property SEVERITY {INFO} [get_bd_intf_pins M_AXI_HPM0_FPD]
set_property SEVERITY {INFO} [get_bd_intf_pins pl_clk0]
set_property SEVERITY {INFO} [get_bd_pins pl_ps_irq0]

# Crear bloque de reset
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0.1 proc_sys_reset_0

# Crear smartconnect entre PS y esclavos AXI4-Lite
create_bd_intf_ip -name S_AXI_HP0_FPD -interface axi
set_property SEVERITY {INFO} [get_bd_intf_pins M_AXI_MM2S]
set_property SEVERITY {INFO} [get_bd_intf_pins M_AXI_S2MM]

# Crear IP libro-fpga:libro:sistolico_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:sistolico_axi:1.0 sistolico_axi_0
set_property SEVERITY {INFO} [get_bd_intf_pins s_axis_ab]
set_property SEVERITY {INFO} [get_bd_intf_pins m_axis_c]

# Crear axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:axi_dma:2.1.14 axi_dma_0
set_property SEVERITY {INFO} [get_bd_intf_pins MM2S]
set_property SEVERITY {INFO} [get_bd_intf_pins S2MM]

# Crear axis_dwidth_converter de 48 a 8 bytes (con tlast)
create_bd_cell -type ip -vlnv xilinx.com:axis_dwidth_converter:1.01 axis_dwidth_converter_0

# Crear smartconnect de datos
set_property SEVERITY {INFO} [get_bd_intf_pins M_AXI_MM2S]
set_property SEVERITY {INFO} [get_bd_intf_pins M_AXI_S2MM]

# Crear xlconcat para mm2s_introut, s2mm_introut e irq
create_bd_cell -type ip -vlnv xilinx.com:xlconcat:2.1.3 xlconcat_0

# Asignar direcciones a los bloques
assign_bd_address [get_bd_intf_pins M_AXI_HP0_FPD]
assign_bd_address [get_bd_intf_pins pl_clk0]
assign_bd_address [get_bd_pins pl_ps_irq0]

# Validar diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e_0 -lint only
