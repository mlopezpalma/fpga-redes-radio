set_param general.maxThreads 4

# Abrir proyecto (en este caso, no hay proyecto abierto)
create_project kv260_som -part xck26-sfvc784-2LV-c -force

create_bd_design -name design_1

# Crear PS con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.0 zynq_ultra_ps_e_0
apply_bd_automation -interface clk -name auto_generated_m_axi_hp0_clk_wiz -instance zynq_ultra_ps_e_0/clk0_wiz
apply_bd_automation -interface rst -name auto_generated_pl_clk0_rst_wiz -instance zynq_ultra_ps_e_0/pl_clk0_rst_wiz

# Configurar PS con preset de la placa
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} CONFIG.PS_S_AXI_AWUSER_WIDTH {0} CONFIG.PS_S_AXI_ARUSER_WIDTH {0}] [get_bd_cells zynq_ultra_ps_e_0]

# Crear AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0

# Crear Processor System Reset
apply_bd_automation -interface rst -name auto_generated_pl_reset -instance processor_system_reset_0

# Crear IP fft_axi con repositorio libro-fpga:libro:fft_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:fft_axi:1.0 fft_axi_0 -repo libro-fpga:libro:fft_axi:1.0

# Crear AXI DMA con 32 bits y sin scatter-gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0 -args { DMA_MODE {AXIM} DATA_WIDTH {32} FREQ_HZ {100000000}}

# Conectar AXI DMA a SmartConnect y registros en M_AXI_HPM0_FPD
apply_bd_automation -interface aclk -name auto_generated_m_axi_hp0_clk_wiz -instance axi_dma_0/clk_wiz

# Crear xlconcat para interrupciones del DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Conectar registros y registros de la IP en M_AXI_HPM0_FPD
assign_bd_address [get_bd_addr_segs {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD/REG}] -range 0x00000000 -size 32
assign_bd_address [get_bd_addr_segs {fft_axi_0/S_AXI/REG}] -range 0x10000000 -size 32
assign_bd_address [get_bd_addr_segs {axi_dma_0/S_AXIS_X/REG}] -range 0x20000000 -size 32

# Conectar interrupciones del DMA a pl_ps_irq0
apply_bd_automation -interface aclk -name auto_generated_pl_clk0_rst_wiz -instance xlconcat_0/clk_wiz

# Configurar reloj y reset para todo
set_property -dict [list CONFIG.PL_CLK0_FREQ {100} CONFIG.PL_RESET_ARESETN {1}] [get_bd_cells zynq_ultra_ps_e_0]

# Validar diseño sin errores
validate_bd_design -design design_1
