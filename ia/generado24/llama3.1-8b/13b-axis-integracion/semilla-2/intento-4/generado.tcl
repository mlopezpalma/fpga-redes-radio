# Crear un nuevo proyecto en Vivado
create_project kv260_design

# Configuración inicial
set_param general.maxThreads 4

# Abrir la placa KV260 (no es necesario abrir un archivo bd si se va a crear todo desde cero)
# open_bd_design {/path/to/kv260_som.bd}

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.0 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_MASTER_INTR_CONNECT {pl_ps_irq0} \
                     CONFIG.APPLY_BOARD_PRESET {1}] $zynq_ultra_ps_e_0

# Crear el bloque M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bridge:2.1 m_axi_hpm0_fpd_0
set_property -dict [list CONFIG.M_WIDTH {32} \
                     CONFIG.M_DEPTH {1024} \
                     CONFIG.S_AXIS_NAME {s_axis_x} \
                     CONFIG.ACLK {pl_clk0}] $m_axi_hpm0_fpd_0

# Crear el bloque ganancia_axi con s_axi al PS por un AXI SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:ganancia_axi:1.0 ganancia_axi_0
set_property -dict [list CONFIG.S_AXI_NAME {s_axi} \
                     CONFIG.ACLK {pl_clk0} \
                     CONFIG.ARESETN {aresetn}] $ganancia_axi_0

# Crear el bloque AXI DMA sin Scatter-Gather, de 16 bits de flujo
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_NAME {s_axis_x} \
                     CONFIG.M_AXIS_NAME {m_axis_y} \
                     CONFIG.MM2S_DATA_WIDTH {16} \
                     CONFIG.S2MM_DATA_WIDTH {16}] $axi_dma_0

# Crear los maestros MM2S y S2MM a S_AXI_HP0_FPD del PS por otro SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bridge:2.1 s_axi_hp0_fpd_0
set_property -dict [list CONFIG.S_AXIS_NAME {m_axis_y} \
                     CONFIG.ACLK {pl_clk0}] $s_axi_hp0_fpd_0

# Crear los bloques de interrupción xlconcat y asignación de señales
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2}] $xlconcat_0

assign_bd_address - buses {[s_axi_hp0_fpd_0/S_AXI_HP0_FPD]}

# Validar el diseño
validate_bd_design
