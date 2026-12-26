# Abrir o crear un nuevo proyecto en Vivado
create_project -name kria_kv260_project -part xilinx.com:kv260_som:part0:1.4

# Configuración inicial
set_param general.maxThreads 4

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.6 {zynq_ultra_ps_e_0}
apply_board_preset {zynq_ultra_ps_e_0}

# Configurar la velocidad del reloj de la placa
set_property -dict [list CONFIG.Clock_Lock_Type {PLL} CONFIG.pl_clk0 {100}] [get_bd_cells zynq_ultra_ps_e_0]

# Crear el bloque M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_lite_ipif_rtl:2.1 {M_AXI_HPM0_FPD_0}
set_property -dict [list CONFIG.Data_Width {32} CONFIG.Address_Width {32}] [get_bd_cells M_AXI_HPM0_FPD_0]

# Crear el bloque Media Exp Axis (libro-fpga)
create_bd_cell -type ip -vlnv libro-fpga:libro:media_exp_axi:1.0 {media_exp_axi_0}
set_property -dict [list CONFIG.s_axi {PS}] [get_bd_cells media_exp_axi_0]
set_property -dict [list CONFIG.aclk {pl_clk0}] [get_bd_cells media_exp_axi_0]
set_property -dict [list CONFIG.aregsel {Processor System Reset}] [get_bd_cells media_exp_axi_0]

# Crear el bloque AXI DMA 7.1
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 {dma_0}
set_property -dict [list CONFIG.M_AXIS_MM2S {s_axis_x} CONFIG.m_axis_y {S_AXIS_S2MM}] [get_bd_cells dma_0]
set_property -dict [list CONFIG.S_AXI_HP0_FPD {S_AXI_HP0_FPD}] [get_bd_cells dma_0]

# Crear el bloque xlconcat para las interrupciones del DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 {xlconcat_0}
set_property -dict [list CONFIG.IN0 {dma_0/M_AXI_MM2S_FPD} CONFIG.IN1 {dma_0/M_AXI_S2MM_FPD}] [get_bd_cells xlconcat_0]

# Conectar los bloques
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins media_exp_axi_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/proc_sys_reset_0/ext_reset_in] [get_bd_pins media_exp_axi_0/aregsel]

# Asignar direcciones a los bloques
assign_bd_address {M_AXI_HPM0_FPD_0}

# Validar el diseño
validate_bd_design
