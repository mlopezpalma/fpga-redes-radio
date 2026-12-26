set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name kria_kv260_proj -part xck26-sfvc784-2LV-c -force

# Abrir el proyecto
open_project kria_kv260_proj.xpr

# Crear un bloque PS zynq_ultra_ps_e con el preset de la placa
create_bd_design -name ps_zynq_ultra_ps_e
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_out0 -type embedded_llocked -view pin -instance mig7s_instance
apply_bd_automation -interface pll -name auto_generated_mig7s_clk_out1 -type embedded_llocked -view pin -instance mig7s_instance
apply_bd_automation -interface axi4 -name auto_generated_s_axi_hp0_fpd -type instance -view port -instance s_axi_hp0_fpd

# Crear un AXI SmartConnect para conectar el PS con la IP libro-fpga:libro:fft_axi:1.0
create_bd_design -name fft_axi_ip
apply_bd_automation -interface axi4 -name auto_generated_s_axi_hp0_fpd -type instance -view port -instance s_axi_hp0_fpd
apply_bd_automation -interface axi4 -name auto_generated_m_axi_hpm0_fpd -type instance -view port -instance m_axi_hpm0_fpd

# Crear un AXI SmartConnect para conectar la IP libro-fpga:libro:fft_axi:1.0 con el DMA
create_bd_design -name dma_ip
apply_bd_automation -interface axi4 -name auto_generated_s_dma_hp0_fpd -type instance -view port -instance s_dma_hp0_fpd

# Crear un AXI DMA para leer las muestras complejas de la memoria y escribir en la memoria
create_bd_design -name dma_ip
apply_bd_automation -interface axi4 -name auto_generated_s_axis_x -type instance -view port -instance s_axis_x
apply_bd_automation -interface axi4 -name auto_generated_m_axis_y -type instance -view port -instance m_axis_y

# Crear un xlconcat para combinar las interrupciones del DMA
create_bd_design -name dma_irq_xlconcat
apply_bd_automation -interface interrupt -name auto_generated_pl_ps_irq0 -type instance -view pin -instance pl_ps_irq0

# Asignar direcciones a los registros de la IP y el DMA
assign_bd_address -tree {fft_axi_ip/registers [get_bd_addr_spaces M_AXI_HPM0_FPD]}
assign_bd_address -tree {dma_ip/registers [get_bd_addr_spaces M_AXI_HPM0_FPD]}

# Establecer las propiedades del reloj y el reset
set_property SEVERITY {INFO} [get_bd_port pl_clk0]
set_property SEVERITY {INFO} [get_bd_net peripheral_aresetn]

# Configurar la IP libro-fpga:libro:fft_axi:1.0 con el repositorio correcto
create_ip -name fft_axi -vendor libro-fpga -library libro -version 1.0

# Validar el diseño sin errores
validate_bd_design

# Imprimir el mapa de direcciones
puts "MAPA DE DIRECCIONES:"
print_board_hierarchy -hierarchical

# Verificar que la IP esté en el mapa de M_AXI_HPM0_FPD
if {[get_property MAP M_AXI_HPM0_FPD]} {
    puts "La IP se ha asignado correctamente a M_AXI_HPM0_FPD"
} else {
    error "La IP no se ha asignado correctamente a M_AXI_HPM0_FPD"
}
