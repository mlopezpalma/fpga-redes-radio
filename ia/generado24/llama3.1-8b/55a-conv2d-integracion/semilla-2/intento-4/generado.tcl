# Establecer parámetros generales
set_param general.maxThreads 4

# Crear proyecto vacío
create_project -name kv260_design -force

# Abrir el proyecto creado
open_project kv260_design/design.xpr

# Crear bloque Zynq UltraPS
create_bd_design -name zynq_ultra_ps_e
set_property -dict [list CONFIG.PART {xilinx.com:kv260_som:part0:1.4}] [get_bd_designs zynq_ultra_ps_e]
set_property -dict [list CONFIG.PRESET_MODE {Preset from block automation}] [get_bd_cells zynq_ultra_ps_e]
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e]
set_property -dict [list CONFIG.pl_clk0 {100MHz}] [get_bd_cells zynq_ultra_ps_e]

# Crear procedimiento de reinicio
proc_sys_reset

# Conectar el PS con los esclavos AXI4-Lite
smartconnect -from [get_bd_intf_pins ps7_0_axi_periph] -to [get_bd_intf_pins axi_timer_0_S00_AXI]

# Agregar la IP CNN
create_bd_cell -type ip -vlnv libro-fpga:libro:cnn_axi:1.0 cnn_axi
set_property -dict [list CONFIG.s_axis_pix_WIDTH {8} CONFIG.s_axis_pix_TUSER_WIDTH {32}] [get_bd_cells cnn_axi]
set_property -dict [list CONFIG.m_axis_car_WIDTH {64} CONFIG.m_axis_car_TUSER_WIDTH {32}] [get_bd_cells cnn_axi]

# Agregar la IP AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_r5:2.1 axi_dma
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {8} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells axi_dma]

# Conectar la IP AXI DMA con la IP CNN y el PS
smartconnect -from [get_bd_intf_pins cnn_axi_s_axis] -to [get_bd_intf_pins axi_dma_MM2S]
smartconnect -from [get_bd_intf_pins axi_dma_S2MM] -to [get_bd_intf_pins cnn_axi_m_axis]

# Agregar la IP Axis Subset Converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_v1_00_A:4.0 axis_subset_converter
set_property -dict [list CONFIG.TUSER_WIDTH {32} CONFIG.TLAST_WIDTH {2}] [get_bd_cells axis_subset_converter]

# Conectar la IP Axis Subset Converter con la IP AXI DMA y la IP CNN
smartconnect -from [get_bd_intf_pins axi_dma_MM2S] -to [get_bd_intf_pins axis_subset_converter_M_AXIS]
set_property -dict [list CONFIG.TUSER_VALUE {1}] [get_bd_cells axis_subset_converter]

# Conectar las salidas del PS con la IP AXI DMA
smartconnect -from [get_bd_intf_pins ps7_0_axi_periph] -to [get_bd_intf_pins axi_dma_S2MM]

# Configurar el ancho de los canales de transferencia
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {64} CONFIG.S_AXIS_DATA_WIDTH {8}] [get_bd_cells cnn_axi]
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {8} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells axi_dma]

# Conectar las interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_v2_1_13 xlconcat
set_property -dict [list CONFIG.NUM_PORTS {1}] [get_bd_cells xlconcat]
smartconnect -from [get_bd_intf_pins pl_ps_irq0] -to [get_bd_intf_pins xlconcat]

# Asignar direcciones a las interfaces
assign_bd_address

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -fsm_cleanup_off -report_coverage_off -create_html_report_off -create_filesets_off
