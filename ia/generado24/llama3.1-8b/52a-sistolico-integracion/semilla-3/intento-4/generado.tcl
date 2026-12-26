# Abrir un proyecto existente o crear uno nuevo
create_project -name project -dir . project.xpr

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear bloque de Zynq UltraPS
create_bd_design -name zynq_ultra_ps_e
set_property part xck26-sfvc784-2LV-c [get_bd_cells zynq_ultra_ps_e]
set_property preset_board kv260_som [get_bd_cells zynq_ultra_ps_e]

# Configurar M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells M_AXI_HPM0_FPD]

# Configurar pl_clk0
set_property -dict [list CONFIG.pl_clk0_FREQ {100} ] [get_bd_cells zynq_ultra_ps_e]

# Crear bloque de proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:interface:proc_sys_reset_rtl:4.0 proc_sys_reset

# Crear bloque de smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 M00_AXI
set_property -dict [list CONFIG.M00_AXI_DATA_WIDTH {32} ] [get_bd_cells M00_AXI]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 S00_AXI
set_property -dict [list CONFIG.S00_AXI_DATA_WIDTH {32} ] [get_bd_cells S00_AXI]

# Crear bloque libro-fpga:sistolico_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:sistolico_axi:1.0 sis_to_axilite
set_property -dict [list CONFIG.s_axis_ab_DATA_WIDTH {64} ] [get_bd_cells sis_to_axilite]
set_property -dict [list CONFIG.tUSER_WIDTH {32} ] [get_bd_cells sis_to_axilite]
set_property -dict [list CONFIG.tLAST_WIDTH {1} ] [get_bd_cells sis_to_axilite]

# Crear bloque axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:2.17 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} ] [get_bd_cells axi_dma_0]

# Crear bloque axis_dwidth_converter de 48 a 8 bytes (con tlast)
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1 dwidth_converter
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {384} ] [get_bd_cells dwidth_converter]
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {8} ] [get_bd_cells dwidth_converter]

# Crear bloque smartconnect de datos entre S_AXI_HP0_FPD y M_AXI_MM2S/M_AXI_S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 MM2S_AXI
set_property -dict [list CONFIG.MM2S_AXI_DATA_WIDTH {64} ] [get_bd_cells MM2S_AXI]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 S2MM_AXI
set_property -dict [list CONFIG.S2MM_AXI_DATA_WIDTH {64} ] [get_bd_cells S2MM_AXI]

# Crear bloque xlconcat para combinación de señales de interrupción
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat
set_property -dict [list CONFIG.NUM_PORTS {3} ] [get_bd_cells xlconcat]
connect_bd_net -net mm2s_introut [get_bd_pins axi_dma_0/MM2S_INTROUT_N]
connect_bd_net -net s2mm_introut [get_bd_pins dwidth_converter/S_AXIS_TLAST]
connect_bd_net -net irq [get_bd_pins sis_to_axilite/IRQ]

# Asignar direcciones de memoria
assign_bd_address -tree {sis_to_axilite S_AXI_HP0_FPD MM2S_AXI M_AXI_MM2S S2MM_AXI}

# Validar diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e
