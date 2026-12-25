set_param general.maxThreads 4

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Crear proyecto vacío
source ./kv260_som.bd

# Crear PS zynq_ultra_ps_e con preset de la placa
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0 -type embedded_lcls_clk_wiz [get_bd_cells /pl_clk0]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:4.9 -path ./kv260_som.bd zynq_ultra_ps_e

# Configurar PS
set_property -dict [list CONFIG.PS7_FPD_HPMAXI_WIDTH {32} CONFIG.PS7_FPD_HPCLK_FREQ {100}] [get_bd_cells /zynq_ultra_ps_e]

# Crear AXI SmartConnect
apply_bd_automation -interface axi4 -name auto_generated_m00_axi -type inst [get_bd_cells /M_AXI_HPM0_FPD]
apply_bd_automation -interface axi4 -name auto_generated_s00_axi -type inst [get_bd_cells /S_AXI_HP0_FPD]

# Crear I2S AXI
create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 -path ./kv260_som.bd i2s_axi

# Configurar I2S AXI
set_property -dict [list CONFIG.BCLK_FREQ {48} CONFIG.LRCK_FREQ {48}] [get_bd_cells /i2s_axi]
set_property -dict [list CONFIG.IRQ {1}] [get_bd_cells /i2s_axi]

# Crear conduits a puertos externos
create_bd_intf_port -name bclk -type axis [get_bd_cells /bclk]
create_bd_intf_port -name lrck -type axis [get_bd_cells /lrck]
create_bd_intf_port -name sd_out -type axis [get_bd_cells /sd_out]
create_bd_intf_port -name sd_in -type axis [get_bd_cells /sd_in]

# Crear AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 -path ./kv260_som.bd axi_dma

# Configurar AXI DMA
set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {48} CONFIG.S_AXIS_S2MM_WIDTH {48}] [get_bd_cells /axi_dma]

# Crear xlconcat para combinar interrupciones del DMA y PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 -path ./kv260_som.bd xlconcat

# Conectar maestros de la SmartConnect con los flujos de la I2S AXI y el AXI DMA
connect_bd_intf_net [get_bd_intf_pins /i2s_axi/s_axis_tx] [get_bd_intf_pins /axi_dma/M_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins /axi_dma/S_AXIS_S2MM] [get_bd_intf_pins /i2s_axi/m_axis_rx]

# Conectar interrupciones
connect_bd_net [get_bd_nets /xlconcat/ina[0]] [get_bd_nets /i2s_axi/irq]
connect_bd_net [get_bd_nets /xlconcat/ina[1]] [get_bd_nets /axi_dma/interrupt]

# Asignar direcciones
assign_bd_address -interface m_axi -offset 0x00000000 [get_bd_intf_pins /M_AXI_HPM0_FPD]
assign_bd_address -interface s_axi -offset 0x40000000 [get_bd_intf_pins /S_AXI_HP0_FPD]

# Validar diseño
validate_bd_design

close_project
