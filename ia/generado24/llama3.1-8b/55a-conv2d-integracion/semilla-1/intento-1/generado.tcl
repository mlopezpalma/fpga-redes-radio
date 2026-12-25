# Configuración general
set_param general.maxThreads 4

# Crear bloque zynq_ultra_ps_e con preset de la placa
create_bd_design -name zynq_ultra_ps_e -part xck26-sfvc784-2LV-c
set_property SEVERITY {INFO} [get_drc_info -message "No 'board_part' attribute found."]
set_property SEVERITY {INFO} [get_drc_info -message "No 'board_part' attribute found."]
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.3 zynq_ultra_ps_e_0

# Configurar M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.pl_clk0_FREQ {100} ] [get_bd_cells zynq_ultra_ps_e_0]

# Crear bloque proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0 proc_sys_reset_0

# Crear bloque smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:smartconnect:2.1 smartconnect_0

# Crear IP libro-fpga:libro:cnn_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:cnn_axi:1.0 cnn_axi_0
set_property -dict [list CONFIG.s_axis_pix_WIDTH {8} CONFIG.s_axis_pix_TUSER_WIDTH {1}] [get_bd_cells cnn_axi_0]
set_property -dict [list CONFIG.m_axis_car_WIDTH {64} CONFIG.m_axis_car_TUSER_WIDTH {1}] [get_bd_cells cnn_axi_0]

# Crear IP axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_r4s10:2.1 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {8} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells axi_dma_0]
create_bd_intercon -name mm2s_axi_intercon
create_bd_intercon -name s2mm_axi_intercon

# Crear IP axis_subset_converter para poner tuser = 1 en la primera palabra de cada transferencia del MM2S
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_v3_0:2.0 axis_subset_converter_0

# Conectar DMA y CNN AXI
connect_bd_net [get_bd_pins cnn_axi_0/s_axis_pix] [get_bd_pins axi_dma_0/MM2S_TDATA]
connect_bd_net [get_bd_pins axi_dma_0/MM2S_TLAST] [get_bd_pins axis_subset_converter_0/tlast]
connect_bd_net [get_bd_pins axis_subset_converter_0/tuser] [get_bd_pins cnn_axi_0/s_axis_pix_tuser]
connect_bd_net [get_bd_pins cnn_axi_0/m_axis_car] [get_bd_pins axi_dma_0/S2MM_TDATA]

# Conectar DMA a S_AXI_HP0_FPD
connect_bd_net [get_bd_pins axi_dma_0/M_AXI_MM2S] [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]
connect_bd_net [get_bd_pins axi_dma_0/M_AXI_S2MM] [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# Crear bloque xlconcat para interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_v2_1_9:2.1 xlconcat_0

# Conectar xlconcat a pl_ps_irq0
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_0/In0]

# Asignar direcciones de memoria
assign_bd_address -tree {zynq_ultra_ps_e_0/S_AXI_HP0_FPD}

# Validar diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e -lint warnings_only false

# Exportar diseño a HDL
write_bd_tcl -force -view all -design zynq_ultra_ps_e
