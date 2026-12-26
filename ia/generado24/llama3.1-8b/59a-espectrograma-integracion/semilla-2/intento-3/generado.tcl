set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name zynq_ultra_ps_e -part xilinx.com:kv260_som:part0:1.4

# Crear un bloque de Zynq UltraPS con el preset de la placa
create_bd_design -name zynq_ultra_ps_e
set_property SEVERITY {ERROR} [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e]

# Configurar el ancho de datos para M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_HPM0_FPD.DATA_WIDTH {32}] [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/M_AXI_HPM0_FPD]

# Configurar el reloj para pl_clk0 a 100 MHz
create_clock -name pl_clk0 -period 10.000000 -waveform {0 1} [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/pl_clk0]

# Procedimiento de reinicio del PS
proc_sys_reset

# Conectar el PS con los esclavos AXI4-Lite mediante smartconnect
create_bd_interconnect -name ps_axi_mst_hp0_fpd -type bus [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_cells /espectrograma_axi]
create_bd_interconnect -name ps_axi_mst_mm2s -type bus [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/M_AXI_MM2S] [get_bd_cells /palabras_axi]

# Agregar la IP libro-fpga:libro:espectrograma_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:espectrograma_axi:1.0 -name espectrograma_axi

# Configurar la IP de espectrógrafo AXI
set_property -dict [list CONFIG.S_AXIS_X_DATA_WIDTH {16} CONFIG.M_AXIS_L_DATA_WIDTH {8}] [get_bd_cells /espectrograma_axi]

# Agregar la IP libro-fpga:libro:palabras_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:palabras_axi:1.0 -name palabras_axi

# Configurar la IP de palabras AXI
set_property -dict [list CONFIG.S_AXIS_ESP_DATA_WIDTH {64} CONFIG.M_AXIS_C_DATA_WIDTH {40}] [get_bd_cells /palabras_axi]

# Agregar un axis_dwidth_converter para convertir la anchura de datos entre las dos IPs
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter_rtl:2.1 -name axis_dwidth_converter

# Configurar el axis_dwidth_converter
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {16} CONFIG.M_AXIS_DATA_WIDTH {8}] [get_bd_cells /axis_dwidth_converter]

# Agregar un axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_rtl:2.1 -name axi_dma

# Configurar el axi_dma
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells /axi_dma]

# Agregar un axis_subset_converter para convertir la anchura de datos entre el axi_dma y la IP de palabras AXI
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_rtl:2.1 -name axis_subset_converter

# Configurar el axis_subset_converter
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {64} CONFIG.M_AXIS_DATA_WIDTH {40}] [get_bd_cells /axis_subset_converter]

# Conectar las IPs y los convertidores de anchura de datos mediante smartconnect
create_bd_interconnect -name ps_axi_mst_espectrograma_axi -type bus [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_cells /espectrograma_axi]
create_bd_interconnect -name axi_dma_mm2s -type bus [get_bd_cells /axi_dma/MM2S_S_AXIS] [get_bd_cells /palabras_axi]
create_bd_interconnect -name axis_dwidth_converter_m_axis -type bus [get_bd_cells /axis_dwidth_converter/M_AXIS] [get_bd_cells /espectrograma_axi]

# Agregar un xlconcat para combinar las IRQ de las IPs y el DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:2.1 -name xlconcat

# Configurar el xlconcat
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_bd_cells /xlconcat]

# Conectar las IRQ mediante smartconnect
create_bd_interconnect -name ps_axi_mst_irq -type bus [get_bd_cells /zynq_ultra_ps_e/zynq_ultra_ps_e/pl_ps_irq0] [get_bd_cells /xlconcat]

# Asignar direcciones a los componentes
assign_bd_address

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e -lint only -fatal_error_only
