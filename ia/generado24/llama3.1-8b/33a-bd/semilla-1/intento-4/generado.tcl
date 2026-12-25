set_param general.maxThreads 4

# Crear proyecto si no existe
if {![info exists ::env(VIVADO_PROJECT)]} {
    set ::env(VIVADO_PROJECT) "sobel_axi_design"
}

create_bd_design -name sobel_axi_design

# Agregar PS zynq_ultra_ps_e con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 -name ps_zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_SAXI_DATA_WIDTH {32} CONFIG.PS_SAXI_AWUSER_WIDTH {1} CONFIG.PS_SAXI_ARUSER_WIDTH {1}] $ps_zynq_ultra_ps_e_0

# Agregar M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_hpm0_fpd:2.0 -name m_axi_hpm0_fpd_0
set_property -dict [list CONFIG.HPM_AXI_DATA_WIDTH {32} CONFIG.HPM_AXI_AWUSER_WIDTH {1} CONFIG.HPM_AXI_ARUSER_WIDTH {1}] $m_axi_hpm0_fpd_0

# Agregar AXI SmartConnect y Processor System Reset
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_100M -instance mig7s_clk_wiz_100M_0 -filter IP
apply_bd_automation -interface reset -name auto_generated_reset_rst -instance rst_ps_zynq_ultra_ps_e_0_100M -filter IP

# Agregar libro-fpga:libro:sobel_axi:1.0 con repositorio pasado como primer argumento
create_bd_cell -type ip -vlnv libro-fpga:libro:sobel_axi:1.0 -name sobel_axi_0 -repository /path/to/repo

# Agregar AXI DMA (axi_dma 7.1)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 -name axi_dma_0
set_property -dict [list CONFIG.M_AXIS_MM2S_DATA_WIDTH {8} CONFIG.S_AXIS_S2MM_DATA_WIDTH {8}] $axi_dma_0

# Agregar SmartConnect para maestros del DMA a S_AXI_HP0_FPD
apply_bd_automation -interface axi4 -name auto_generated_s_axi_hp0_fpd_m0 -instance s_axi_hp0_fpd_m0_0 -filter IP

# Asignar direcciones y validar diseño
assign_bd_address [get_bd_cells m_axi_hpm0_fpd_0]
assign_bd_address [get_bd_cells sobel_axi_0]
assign_bd_address [get_bd_cells axi_dma_0]

validate_bd_design
