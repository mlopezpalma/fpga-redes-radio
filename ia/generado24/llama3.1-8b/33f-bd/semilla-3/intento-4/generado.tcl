set_param general.maxThreads 4

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agregar PS zynq_ultra_ps_e con preset de la placa
create_bd_design -name kv260_design
create_bd_cell -type ip -reference xilinx.com:zynq_ultra_ps_e:1.0 kv260_ps
set_property -dict [list CONFIG.PS7_FPD_NUM_PCS_PORTS {2}] [get_bd_cells kv260_ps]
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_0 -type enabled_clock [get_bd_pins kv260_ps/clk50M]
apply_bd_automation -interface reset -name auto_reset_wiz_0 -type reset [get_bd_pins kv260_ps/aresetn]

# Agregar M_AXI_HPM0_FPD y pl_clk0
create_bd_intf_ip -name M_AXI_HPM0_FPD -loc 0 -type axi [ip.provider xilinx.com:axi:2.0]
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] [get_bd_intf_pins kv260_ps/M_AXI_HPM0_FPD]
create_bd_cell -type ip -reference xilinx.com:logi_core:clocks:1.4 pl_clk0
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_1 -type enabled_clock [get_bd_pins pl_clk0/pl_clk0]

# Agregar AXI SmartConnect y Processor System Reset
create_bd_cell -type ip -reference xilinx.com:board_xilinx:smartconnect:1.0 smartconnect_0
apply_bd_automation -interface reset -name auto_reset_wiz_1 -type reset [get_bd_pins smartconnect_0/aresetn]
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_2 -type enabled_clock [get_bd_pins smartconnect_0/clk]
create_bd_cell -type ip -reference xilinx.com:board_xilinx:processor_system_reset:1.0 psr

# Agregar AXI DMA
create_bd_cell -type ip -reference xilinx.com:axi_dma:7.1 dma
set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {8} CONFIG.S_AXIS_S2MM_WIDTH {8}] [get_bd_intf_pins dma/M_AXIS_MM2S]
set_property -dict [list CONFIG.m_axis_y_WIDTH {8}] [get_bd_intf_pins dma/m_axis_y]

# Agregar morfologia_axi
create_bd_cell -type ip libro-fpga:libro:morfologia_axi:1.0 morph_erosion
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_3 -type enabled_clock [get_bd_pins morph_erosion/aclk]
set_property -dict [list CONFIG.aresetn {1}] [get_bd_pins morph_erosion/aresetn]
connect_bd_net [get_bd_intf_pins kv260_ps/s_axis_x] [get_bd_intf_pins morph_erosion/s_axis_x]

create_bd_cell -type ip libro-fpga:libro:morfologia_axi:1.0 morph_dilation
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_4 -type enabled_clock [get_bd_pins morph_dilation/aclk]
set_property -dict [list CONFIG.aresetn {1}] [get_bd_pins morph_dilation/aresetn]
connect_bd_net [get_bd_intf_pins kv260_ps/s_axis_x] [get_bd_intf_pins morph_dilation/s_axis_x]

# Conectar DMA a primera instancia de morfologia_axi
set_property -dict [list CONFIG.s_axis_x_WIDTH {8}] [get_bd_intf_pins kv260_ps/s_axis_x]
connect_bd_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_pins morph_erosion/s_axis_x]

# Conectar DMA a segunda instancia de morfologia_axi
set_property -dict [list CONFIG.s_axis_x_WIDTH {8}] [get_bd_intf_pins kv260_ps/s_axis_x]
connect_bd_net [get_bd_intf_pins morph_dilation/m_axis_y] [get_bd_intf_pins kv260_ps/s_axis_x]

# Conectar DMA a S_AXIS_S2MM del DMA
set_property -dict [list CONFIG.S_AXIS_S2MM_WIDTH {8}] [get_bd_intf_pins dma/S_AXIS_S2MM]
connect_bd_net [get_bd_intf_pins morph_dilation/m_axis_y] [get_bd_intf_pins dma/S_AXIS_S2MM]

# Conectar maestros del DMA a S_AXI_HP0_FPD
create_bd_cell -type ip xilinx.com:board_xilinx:smartconnect:1.0 smartconnect_1
apply_bd_automation -interface reset -name auto_reset_wiz_5 -type reset [get_bd_pins smartconnect_1/aresetn]
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_6 -type enabled_clock [get_bd_pins smartconnect_1/clk]
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32}] [get_bd_intf_pins smartconnect_1/S_AXI_HP0_FPD]
connect_bd_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_pins smartconnect_1/S_AXI_HP0_FPD]

# Conectar registros del DMA y de las dos IP a M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] [get_bd_intf_pins kv260_ps/M_AXI_HPM0_FPD]
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32}] [get_bd_intf_pins ps/M_AXI_HPM0_FPD]
connect_bd_net [get_bd_intf_pins dma/S_AXIS_S2MM] [get_bd_intf_pins smartconnect_1/S_AXI_HP0_FPD]

# Conectar interrupciones del DMA a pl_ps_irq0
create_bd_cell -type ip xilinx.com:board_xilinx:xlconcat:1.0 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_intf_pins xlconcat_0/IN]
connect_bd_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_pins smartconnect_1/S_AXI_HP0_FPD]

# Asignar direcciones de memoria
assign_bd_address -interface axi -instance kv260_ps -addr 0x00000000

# Validar diseño sin errores
validate_bd_design

# Exportar diseño a archivo HDL
export_design -action write_bd_tcl -force kv260_design.tcl
