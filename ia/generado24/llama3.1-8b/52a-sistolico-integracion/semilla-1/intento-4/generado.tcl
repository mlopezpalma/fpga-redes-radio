# Configuración general
set_param general.maxThreads 4

# Abre o crea un proyecto
open_bd_design

# Crear bloque zynq_ultra_ps_e con preset de la placa
create_bd_design -name zynq_ultra_ps_e_0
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

# Configurar el bloque zynq_ultra_ps_e con preset de la placa
set_property board_part xilinx.com:kv260_som:part0:1.4 [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_freq 100MHz [get_bd_pins pl_clk0]

# Validar diseño sin errores ni avisos críticos
validate_bd_design -lint only

# Conectar los esclavos AXI4-Lite al PS
make_bd_intf_connections -from S_AXI_HP0_FPD -to [get_bd_intf_pins M_AXI_HPM0_FPD]
make_bd_intf_connections -from M_AXI_MM2S -to [get_bd_intf_pins MM2S]
make_bd_intf_connections -from M_AXI_S2MM -to [get_bd_intf_pins S2MM]

# Conectar el sistolico_axi al axi_dma
make_bd_intf_connections -from s_axis_ab -to [get_bd_intf_pins MM2S]
make_bd_intf_connections -from m_axis_c -to [get_bd_intf_pins S2MM]

# Conectar el axis_dwidth_converter al axi_dma
make_bd_intf_connections -from M_AXIS -to [get_bd_intf_pins MM2S]
make_bd_intf_connections -from S_AXIS -to [get_bd_intf_pins S2MM]

# Conectar el xlconcat a los intrus del axi_dma y el sistolico_axi
make_bd_intf_connections -from mm2s_introut -to [get_bd_intf_pins irq]
make_bd_intf_connections -from s2mm_introut -to [get_bd_intf_pins irq]
