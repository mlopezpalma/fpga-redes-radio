# Crear un nuevo proyecto
create_project -name zynq_ultra_ps_e -part xilinx.com:kv260_som:part0:1.4

# Configuración general
set_param general.maxThreads 4

# Crear bloque zynq_ultra_ps_e con preset de la placa
create_bd_design -name zynq_ultra_ps_e
set_property SEVERITY {INFO} [get_bd_cells /zynq_ultra_ps_e]

# Configuración del bloque M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] [get_bd_intf_pins /zynq_ultra_ps_e/M_AXI_HPM0_FPD/s_axi_m_data]

# Configuración del reloj pl_clk0 a 100 MHz
create_bd_clock -name pl_clk0 -period 10.000000

# Crear bloque proc_sys_reset
create_bd_design -name proc_sys_reset
set_property SEVERITY {INFO} [get_bd_cells /proc_sys_reset]

# Crear bloque smartconnect entre el PS y los esclavos AXI4-Lite
create_bd_intf_ip -name S_AXI_HP0_FPD -type axi4lite
create_bd_intf_ip -name M_AXI_MM2S -type axi
create_bd_intf_ip -name M_AXI_S2MM -type axi

# Crear bloque libro-fpga:libro:cfar_axi:1.0
create_bd_design -name cfar_axi -ip_name libro-fpga:libro:cfar_axi:1.0
set_property SEVERITY {INFO} [get_bd_cells /cfar_axi]

# Configuración de la IP libro-fpga:libro:cfar_axi:1.0
set_property -dict [list CONFIG.s_axis_esp_DATA_WIDTH {48}] [get_bd_intf_pins /cfar_axi/s_axis_esp]
set_property -dict [list CONFIG.m_axis_det_DATA_WIDTH {8}] [get_bd_intf_pins /cfar_axi/m_axis_det]
set_property -dict [list CONFIG.m_axis_ocu_DATA_WIDTH {16}] [get_bd_intf_pins /cfar_axi/m_axis_ocu]

# Crear bloque axi_dma sin Scatter Gather
create_bd_design -name axi_dma
set_property SEVERITY {INFO} [get_bd_cells /axi_dma]

# Configuración del bloque axi_dma
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64}] [get_bd_intf_pins /axi_dma/s_axis_esp]
set_property -dict [list CONFIG.S2MM_DATA_WIDTH {16}] [get_bd_intf_pins /axi_dma/m_axis_ocu]

# Crear bloque axis_subset_converter de 8 a 6 bytes
create_bd_design -name axis_subset_converter
set_property SEVERITY {INFO} [get_bd_cells /axis_subset_converter]

# Configuración del bloque axis_subset_converter
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {8}] [get_bd_intf_pins /axis_subset_converter/s_axis]
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {6}] [get_bd_intf_pins /axis_subset_converter/m_axis]

# Crear bloque axis_data_fifo de 64 palabras
create_bd_design -name axis_data_fifo
set_property SEVERITY {INFO} [get_bd_cells /axis_data_fifo]

# Configuración del bloque axis_data_fifo
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {8}] [get_bd_intf_pins /axis_data_fifo/m_axis]
set_property -dict [list CONFIG.FIFO_DEPTH {64}] [get_bd_intf_pins /axis_data_fifo/s_axis]

# Crear bloque xlconcat para interrupciones
create_bd_design -name xlconcat
set_property SEVERITY {INFO} [get_bd_cells /xlconcat]

# Configuración del bloque xlconcat
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_intf_pins /xlconcat/pl_ps_irq0]
set_property -dict [list CONFIG.OUTPUT_RESET_VALUE {0}] [get_bd_intf_pins /xlconcat/pl_ps_irq0]

# Asignar direcciones a los bloques
assign_bd_address -interface axi /zynq_ultra_ps_e/S_AXI_HP0_FPD
assign_bd_address -interface axi /cfar_axi/M_AXI_MM2S
assign_bd_address -interface axi /axi_dma/M_AXI_S2MM

# Validar diseño sin errores ni avisos críticos
validate_bd_design -design_name zynq_ultra_ps_e -fatal_error 0 -critical_warning 0

# Exportar diseño a archivo HDL
write_bd_tcl -force -design_name zynq_ultra_ps_e -file design.tcl
