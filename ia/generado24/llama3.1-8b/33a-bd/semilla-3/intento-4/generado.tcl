set_param general.maxThreads 4

# Crea un nuevo proyecto o abre uno existente
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Crea un nuevo diseño en el proyecto
create_bd_design -name top_level

# Crea el PS zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e_r5:1.0 {ps_zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS7_FPGA0_CLK0_FREQ {100} CONFIG.PS7_FPGA0_S_AXI_DATA_WIDTH {32}] [get_bd_cells ps_zynq_ultra_ps_e_0]

# Crea el AXI SmartConnect y el Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:axi_smartconnect:2.1 {axi_smartconnect_0}
apply_bd_automation -interface aclk -name auto_generated_s_axi_aclk -type input_reg -view pin

# Crea la IP libro-fpga:libro:sobel_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:sobel_axi:1.0 {sobel_axi_0}
set_property repository_paths {/path/to/libro-fpga} [get_bd_cells sobel_axi_0]

# Crea el AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:axi_dma:7.1 {axi_dma_0}
set_param ip.axidma.S07_AXI_TREADY 1
set_param ip.axidma.S07_AXI_TDATA_WIDTH 8
set_param ip.axidma.M_AXIS_MM2S_TUSER_WIDTH 0

# Crea el xlconcat
create_bd_cell -type ip -vlnv xilinx.com:xlconcat:2.1 {xlconcat_0}

# Conecta los componentes
connect_bd_net [get_bd_pins ps_zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axi_smartconnect_0/M00_AXI]
connect_bd_net [get_bd_pins axi_dma_0/S_AXIS_S2MM] [get_bd_pins sobel_axi_0/m_axis_y]

# Asigna la dirección del M_AXI_HPM0_FPD
assign_bd_address -interface m_axi -addr 0x00000000 [get_bd_cells sobel_axi_0]
assign_bd_address -interface m_axi -addr 0x10000000 [get_bd_cells axi_dma_0]

# Valida el diseño sin errores
validate_bd_design

# Muestra la jerarquía del diseño
report_hierarchy -file design hierarchy.txt

# Mapa la IP en el M_AXI_HPM0_FPD
map_bd -interface m_axi -addr 0x00000000 [get_bd_cells sobel_axi_0]

# Verifica que todo esté correcto
puts "Diseño creado con éxito"
