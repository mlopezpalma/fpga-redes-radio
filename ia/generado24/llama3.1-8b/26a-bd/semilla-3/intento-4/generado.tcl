set_param general.maxThreads 4

# Cerrar el proyecto actual
close_project

# Crear un nuevo proyecto
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Abrir el proyecto recién creado
open_project kv260_design

# Crear un nuevo diseño en el proyecto
create_bd_design -name kv260_design

# Crear PS zynq_ultra_ps_e con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.6 {ps_zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS_S_AXI_HP0_FPD_WIDTH {32} CONFIG.PS_PL_CLK0_FREQ {100}] $ps_zynq_ultra_ps_e_0

# Crear AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 {smartconnect_0}
set_property -dict [list CONFIG.S_AXI_HP0_FPD_WIDTH {32} CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] $smartconnect_0

# Crear Processor System Reset
apply_bd_automation -interface clk -name auto_pl_clk0 -type implicit Clifford_XilinxRefClkWiz  -filter IP == "clifford_xilinxrefclkwiz" 
apply_bd_automation -interface reset -name auto_peripheral_aresetn -type implicit Reset  -filter IP == "Reset"

# Crear AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_rtl:7.1 {axi_dma_0}
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {16}] $axi_dma_0

# Crear xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:2.1 {xlconcat_0}

# Conectar componentes
connect_bd_net [get_bd_pins ps_zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_ports M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins smartconnect_0/M_AXI_HPM0_FPD] [get_bd_pins ps_zynq_ultra_ps_e_0/S_AXI_HP0_FPD]
connect_bd_net [get_bd_pins axi_dma_0/MM2S_TREADY] [get_bd_pins fir_axi_0/s_axis_x_tvalid]
connect_bd_net [get_bd_pins fir_axi_0/s_axis_x_tready] [get_bd_pins axi_dma_0/MM2S_TREADY]
connect_bd_net [get_bd_pins axi_dma_0/S2MM_TVALID] [get_bd_pins fir_axi_0/m_axis_y_tvalid]
connect_bd_net [get_bd_pins fir_axi_0/m_axis_y_tready] [get_bd_pins axi_dma_0/S2MM_TVALID]

# Conectar maestros del DMA a S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 {smartconnect_1}
set_property -dict [list CONFIG.S_AXI_HP0_FPD_WIDTH {32} CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] $smartconnect_1
connect_bd_net [get_bd_pins smartconnect_1/M_AXI_HPM0_FPD] [get_bd_pins axi_dma_0/MM2S_TVALID]
connect_bd_net [get_bd_pins smartconnect_1/S_AXI_HP0_FPD] [get_bd_pins ps_zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# Conectar registros del DMA y de la IP a M_AXI_HPM0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:2.1 {xlconcat_1}
set_property -dict [list CONFIG.NUM_PORTS {4}] $xlconcat_1
connect_bd_net [get_bd_pins axi_dma_0/MM2S_TVALID] [get_bd_pins xlconcat_1/In0]
connect_bd_net [get_bd_pins fir_axi_0/s_axis_x_tvalid] [get_bd_pins xlconcat_1/In1]
connect_bd_net [get_bd_pins axi_dma_0/S2MM_TVALID] [get_bd_pins xlconcat_1/In2]
connect_bd_net [get_bd_pins fir_axi_0/m_axis_y_tvalid] [get_bd_pins xlconcat_1/In3]

# Conectar interruptos del DMA a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:2.1 {xlconcat_2}
set_property -dict [list CONFIG.NUM_PORTS {2}] $xlconcat_2
connect_bd_net [get_bd_pins axi_dma_0/MM2S_INTR] [get_bd_pins xlconcat_2/In0]
connect_bd_net [get_bd_pins fir_axi_0/m_axis_y_tvalid] [get_bd_pins xlconcat_2/In1]

# Conectar xlconcat a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:2.1 {xlconcat_3}
set_property -dict [list CONFIG.NUM_PORTS {4}] $xlconcat_3
connect_bd_net [get_bd_pins xlconcat_2/Out] [get_bd_pins xlconcat_3/In0]
connect_bd_net [get_bd_pins fir_axi_0/s_axis_x_tvalid] [get_bd_pins xlconcat_3/In1]
connect_bd_net [get_bd_pins axi_dma_0/S2MM_TVALID] [get_bd_pins xlconcat_3/In2]
connect_bd_net [get_bd_pins ps_zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_3/In3]

# Asignar direcciones a los componentes
assign_bd_address -tree {ps_zynq_ultra_ps_e_0 S_AXI_HP0_FPD}

# Validar diseño
validate_bd_design

# Mapear la IP en M_AXI_HPM0_FPD
map_bd_design
