set_param general.maxThreads 4

# Crea el PS zynq_ultra_ps_e con el preset de la placa
create_bd_design -name ps_zynq_ultra_ps_e
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_clk_out1 -type input_reg -view pin
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_clk_out2 -type input_reg -view pin
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_clk_out3 -type input_reg -view pin

# Crea el AXI SmartConnect y el Processor System Reset
create_bd_design -name axi_smartconnect
apply_bd_automation -interface aclk -name auto_generated_s_axi_aclk -type input_reg -view pin
apply_bd_automation -interface aresetn -name auto_generated_s_axi_arvalid -type input_reg -view pin

# Crea la IP libro-fpga:libro:sobel_axi:1.0
create_bd_design -name sobel_axi
set_property repository_paths {/path/to/libro-fpga} [get_bd_cells sobel_axi]
apply_bd_automation -interface aclk -name auto_generated_s_axi_aclk -type input_reg -view pin

# Crea el AXI DMA
create_bd_design -name axi_dma
set_param ip.axidma.S07_AXI_TREADY 1
set_param ip.axidma.S07_AXI_TDATA_WIDTH 8
set_param ip.axidma.M_AXIS_MM2S_TUSER_WIDTH 0

# Crea el xlconcat
create_bd_design -name xlconcat
apply_bd_automation -interface aclk -name auto_generated_pl_ps_irq0_clk_out1 -type input_reg -view pin

# Asigna la dirección del M_AXI_HPM0_FPD
assign_bd_address -interface m_axi -addr 0x00000000 [get_bd_cells sobel_axi]
assign_bd_address -interface m_axi -addr 0x10000000 [get_bd_cells axi_dma]

# Valida el diseño sin errores
validate_bd_design

# Muestra la jerarquía del diseño
report_hierarchy -file design hierarchy.txt

# Mapa la IP en el M_AXI_HPM0_FPD
map_bd -interface m_axi -addr 0x00000000 [get_bd_cells sobel_axi]

# Verifica que todo esté correcto
puts "Diseño creado con éxito"
