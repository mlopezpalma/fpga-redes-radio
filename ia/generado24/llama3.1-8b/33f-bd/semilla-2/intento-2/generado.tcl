set_param general.maxThreads 4

# Obtener el nombre del repositorio desde la línea de comandos
set repo $argv(1)

# Crear el bloque de apertura morfológica
create_bd_design -name libro_morfologia_axi_erosion -repo $repo
create_bd_design -name libro_morfologia_axi_dilatacion -repo $repo

# Agregar las instancias de la IP Morfología AXI
add_bd_cells -hierarchical libro_morfologia_axi_erosion/libro_morfologia_axi/instance0
set_property -dict [list CONFIG.ACLK {pl_clk0}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0]
set_property -dict [list CONFIG.ARST_N {peripheral_aresetn}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0]
set_property -dict [list CONFIG.S_AXI {s_axi}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0]
set_property -dict [list CONFIG.S_AXIS_X {8{[expr {[get_bd_pins libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/s_axis_x]}]}}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0]
set_property -dict [list CONFIG.M_AXIS_Y {8{[expr {[get_bd_pins libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/m_axis_y]}]}}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0]

add_bd_cells -hierarchical libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1
set_property -dict [list CONFIG.ACLK {pl_clk0}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1]
set_property -dict [list CONFIG.ARST_N {peripheral_aresetn}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1]
set_property -dict [list CONFIG.S_AXI {s_axi}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1]
set_property -dict [list CONFIG.S_AXIS_X {8{[expr {[get_bd_pins libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/s_axis_x]}]}}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1]
set_property -dict [list CONFIG.M_AXIS_Y {8{[expr {[get_bd_pins libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/m_axis_y]}]}}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1]

# Crear el bloque de PS Zynq ULTRA
create_bd_design -name zynq_ultra_ps_e

# Agregar la instancia de PS Zynq ULTRA
add_bd_cells -hierarchical zynq_ultra_ps_e/zynq_ultra_ps_e/processing_system7_0
set_property -dict [list CONFIG.PRESET_NAME {preset}] [get_bd_cells zynq_ultra_ps_e/zynq_ultra_ps_e/processing_system7_0]

# Crear el bloque de AXI SmartConnect
create_bd_design -name axi_smartconnect

# Agregar la instancia de AXI SmartConnect
add_bd_cells -hierarchical axi_smartconnect/axi_smartconnect_0
set_property -dict [list CONFIG.S_AXI {s_axi}] [get_bd_cells axi_smartconnect/axi_smartconnect_0]
set_property -dict [list CONFIG.M_AXI {M_AXI_HPM0_FPD}] [get_bd_cells axi_smartconnect/axi_smartconnect_0]

# Crear el bloque de AXI DMA
create_bd_design -name axi_dma

# Agregar la instancia de AXI DMA
add_bd_cells -hierarchical axi_dma/axi_dma_0
set_property -dict [list CONFIG.S_AXIS_MM2S {s_axis_x}] [get_bd_cells axi_dma/axi_dma_0]
set_property -dict [list CONFIG.M_AXIS_S2MM {m_axis_y}] [get_bd_cells axi_dma/axi_dma_0]

# Conectar los maestros del DMA a S_AXI_HP0_FPD
add_bd_cells -hierarchical axi_smartconnect/axi_smartconnect_1
set_property -dict [list CONFIG.S_AXI {S_AXI_HP0_FPD}] [get_bd_cells axi_smartconnect/axi_smartconnect_1]
set_property -dict [list CONFIG.M_AXI {M_AXI_HPM0_FPD}] [get_bd_cells axi_smartconnect/axi_smartconnect_1]

# Conectar los registros del DMA y de las dos IP a M_AXI_HPM0_FPD
add_bd_cells -hierarchical libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/reg0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_bd_cells libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/reg0]
add_bd_cells -hierarchical libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/reg0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_bd_cells libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/reg0]
add_bd_cells -hierarchical axi_dma/axi_dma_0/reg0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_bd_cells axi_dma/axi_dma_0/reg0]

# Crear el bloque de Processor System Reset
create_bd_design -name processor_system_reset

# Agregar la instancia de Processor System Reset
add_bd_cells -hierarchical processor_system_reset/processor_system_reset_0

# Conectar las interrupciones del DMA a pl_ps_irq0
create_bd_design -name xlconcat
add_bd_cells -hierarchical xlconcat/xlconcat_0
set_property -dict [list CONFIG.INPUTS {pl_ps_irq0}] [get_bd_cells xlconcat/xlconcat_0]

# Conectar el reloj y la señal de reset del PS a las IP
connect_bd_net [get_bd_pins libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/aclk] [get_bd_pins zynq_ultra_ps_e/zynq_ultra_ps_e/processing_system7_0/pl_clk]
connect_bd_net [get_bd_pins libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/aclk] [get_bd_pins zynq_ultra_ps_e/zynq_ultra_ps_e/processing_system7_0/pl_clk]
connect_bd_net [get_bd_pins axi_dma/axi_dma_0/s_axis_mm2s_tuser_valid] [get_bd_pins libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/m_axis_y]
connect_bd_net [get_bd_pins axi_dma/axi_dma_0/m_axis_s2mm_tuser_valid] [get_bd_pins libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/s_axis_x]

# Validar el diseño
validate_bd_design

# Asignar la dirección del mapa de M_AXI_HPM0_FPD a las IP
assign_bd_address -interface axi libro_morfologia_axi_erosion/libro_morfologia_axi/instance0/S_AXI [get_bd_addr_spaces M_AXI_HPM0_FPD]
assign_bd_address -interface axi libro_morfologia_axi_dilatacion/libro_morfologia_axi/instance1/S_AXI [get_bd_addr_spaces M_AXI_HPM0_FPD]
assign_bd_address -interface axi axi_dma/axi_dma_0/S_AXI [get_bd_addr_spaces M_AXI_HPM0_FPD]

# Imprimir el mapa de direcciones
print_bd_addr_spaces

# Exportar el diseño a un archivo HDF
export_design -flow vivado -language Vivado 2024.2 -name libro_morfologia_axi_erosion -Hierarchy libro_morfologia_axi_erosion -Hierarchy libro_morfologia_axi_dilatacion -Hierarchy zynq_ultra_ps_e -Hierarchy axi_smartconnect -Hierarchy axi_dma -Hierarchy processor_system_reset
