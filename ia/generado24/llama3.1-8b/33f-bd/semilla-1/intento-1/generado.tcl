set_param general.maxThreads 4

create_bd_design -name morfologia_kv260 -part xck26-sfvc784-2LV-c

# Agregar la IP libro-fpga:libro:morfologia_axi:1.0 con aclk, aresetn, s_axi, s_axis_x y m_axis_y de 8 bits con tuser de 1
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_erosion
set_property -dict [list CONFIG.C_AXI_DATA_WIDTH {32} CONFIG.C_AXI_ID_WIDTH {4} CONFIG.C_AXIS_TDATA_WIDTH {8} CONFIG.C_AXIS_TKEEP_WIDTH {0} CONFIG.C_AXIS_TLAST_WIDTH {0} CONFIG.C_AXIS_TUSER_WIDTH {1}] $morfologia_axi_erosion
set_property -dict [list CONFIG.C_S_AXIS_X_DATA_WIDTH {8} CONFIG.C_S_AXIS_X_KEEP_WIDTH {0} CONFIG.C_S_AXIS_X_LAST_WIDTH {0} CONFIG.C_S_AXIS_X_USER_WIDTH {1}] $morfologia_axi_erosion
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_dilatacion
set_property -dict [list CONFIG.C_AXI_DATA_WIDTH {32} CONFIG.C_AXI_ID_WIDTH {4} CONFIG.C_AXIS_TDATA_WIDTH {8} CONFIG.C_AXIS_TKEEP_WIDTH {0} CONFIG.C_AXIS_TLAST_WIDTH {0} CONFIG.C_AXIS_TUSER_WIDTH {1}] $morfologia_axi_dilatacion
set_property -dict [list CONFIG.C_S_AXIS_X_DATA_WIDTH {8} CONFIG.C_S_AXIS_X_KEEP_WIDTH {0} CONFIG.C_S_AXIS_X_LAST_WIDTH {0} CONFIG.C_S_AXIS_X_USER_WIDTH {1}] $morfologia_axi_dilatacion

# Agregar la PS zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 ps_zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {128} CONFIG.PS_S_AXI_ACLK_FREQ_HZ {100000000}] $ps_zynq_ultra_ps_e_0

# Agregar M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_port -name M_AXI_HPM0_FPD_M00_ACLK -type clk
set_property -dict [list CONFIG.FREQ_HZ {100000000}] $M_AXI_HPM0_FPD_M00_ACLK

# Agregar AXI SmartConnect y Processor System Reset por apply_bd_automation
apply_bd_automation -interface aclk -name auto_pl_clk0 -type implicit_clock
apply_bd_automation -interface aresetn -name auto_pl_ps_reset_sync -type reset_sync

# Agregar AXI DMA (axi_dma 7.1, sin scatter-gather, flujos de 8 bits)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.C_AXI_DATA_WIDTH {32} CONFIG.C_AXI_ID_WIDTH {4}] $axi_dma_0

# Conectar el DMA a la primera instancia de morfologia_axi (erosión)
connect_bd_net -net s_axis_x_morfologia_axi_erosion_1 [get_bd_ports S_AXIS_S2MM] [get_bd_cells morfologia_axi_erosion]
set_property -dict [list CONFIG.C_M_AXIS_MM2S_DATA_WIDTH {8} CONFIG.C_M_AXIS_MM2S_KEEP_WIDTH {0} CONFIG.C_M_AXIS_MM2S_LAST_WIDTH {0}] $axi_dma_0

# Conectar el DMA a la segunda instancia de morfologia_axi (dilatación)
connect_bd_net -net s_axis_x_morfologia_axi_dilatacion_1 [get_bd_ports S_AXIS_S2MM] [get_bd_cells morfologia_axi_dilatacion]
set_property -dict [list CONFIG.C_M_AXIS_MM2S_DATA_WIDTH {8} CONFIG.C_M_AXIS_MM2S_KEEP_WIDTH {0} CONFIG.C_M_AXIS_MM2S_LAST_WIDTH {0}] $axi_dma_0

# Conectar el DMA a M_AXI_HPM0_FPD
connect_bd_net -net m_axis_y_morfologia_axi_dilatacion_1 [get_bd_ports S_AXI_HP0_FPD] [get_bd_cells axi_dma_0]

# Agregar registros del DMA y de las dos IP en M_AXI_HPM0_FPD
create_bd_addr -name M_AXI_HPM0_FPD_M00_ARESETN -type resetn
set_property -dict [list CONFIG.C_ADDR_WIDTH {32} CONFIG.C_DATA_WIDTH {32}] $M_AXI_HPM0_FPD_M00_ARESETN

# Agregar interrupciones del DMA a pl_ps_irq0 por un xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net -net pl_ps_irq0 [get_bd_ports pl_ps_irq0] [get_bd_cells xlconcat_0]

# Asignar direcciones y validar el diseño sin errores
assign_bd_address -interface M_AXI -name M_AXI_HPM0_FPD_M00_ARESETN [get_bd_addr_spaces M_AXI_HPM0_FPD_M00_ARESETN]
validate_bd_design

# Imprimir el mapa de la IP en M_AXI_HPM0_FPD
print_board -all
