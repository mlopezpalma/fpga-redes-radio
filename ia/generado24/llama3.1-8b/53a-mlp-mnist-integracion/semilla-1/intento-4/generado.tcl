# Abrir o crear un proyecto si no existe
if {[file exist "kria_kv260_proj.xpr"]} {
  open_project kria_kv260_proj
} else {
  create_project -name kria_kv260_proj -lang VHDL
}

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear bloque Zynq UltraPS-E con preset de la placa
create_bd_design -name zynq_ultra_ps_e
set_property -dict [list CONFIG.PART {xilinx.com:kv260_som:part0:1.4}] [get_bd_cells zynq_ultra_ps_e]

# Crear bloque de reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.0 proc_sys_reset

# Conectar el PS con los esclavos AXI4-Lite mediante smartconnect
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.0 smartconnect_0
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.0 smartconnect_1
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.0 smartconnect_2
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]

# Crear bloque MLP AXI con 64 bits en s_axis_img y 40 bits en m_axis_c
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_axi:1.0 mlp_axi_0
set_property -dict [list CONFIG.S_AXIS_IMG_WIDTH {64}] [get_bd_cells s_axis_img]
set_property -dict [list CONFIG.M_AXIS_C_WIDTH {40}] [get_bd_cells m_axis_c]

# Crear bloque DMA sin Scatter Gather con MM2S de 64 bits y S2MM de 64 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.1.14 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64}] [get_bd_cells s_axis_img]
set_property -dict [list CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells m_axis_c]

# Crear bloque Subset Converter que pase de 5 a 8 bytes (relleno a cero) y ponga tlast en cada palabra
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1.3 axis_subset_converter_0

# Conectar el DMA con el Subset Converter mediante smartconnect de datos
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.0 smartconnect_3
set_property -dict [list CONFIG.S_AXI_HP0_FPD_HPM0_AXI_DATA_WIDTH {32}] [get_bd_cells S_AXI_HP0_FPD]

# Conectar la IP por un xlconcat a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.3 xlconcat_0

# Asignar direcciones a los bloques
assign_bd_address [get_bd_cells proc_sys_reset]
assign_bd_address [get_bd_cells mlp_axi_0]
assign_bd_address [get_bd_cells axi_dma_0]

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design_name zynq_ultra_ps_e -check_for_undefined_variables 1 -run_all_checks 1 -fail_on_error 0 -fail_on_warning 0 -verbose 2

# Exportar el proyecto
export_project -file kria_kv260_proj.xpr
