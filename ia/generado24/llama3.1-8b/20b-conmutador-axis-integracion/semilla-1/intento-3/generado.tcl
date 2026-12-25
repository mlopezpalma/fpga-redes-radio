# Configuración inicial
set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Crear un nuevo diseño
create_bd_design -name design_1

# Agregar la placa KV260 como parte del diseño
add_files -fileset sources_1 [glob /path/to/xilinx.com:kv260_som:part0:1.4]

# Crear un bloque de zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.0 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS7_S_AXI_ENABLE_SG {1} CONFIG.PS7_S_AXI_DATA_WIDTH {32}] $zynq_ultra_ps_e_0

# Crear un bloque de M_AXIS_FPD con 32 bits y pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:M_AXIS_FPD:2.1 m_axis_fpd_0
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.M_AXIS_TDATA_NUM_BYTES {4}] $m_axis_fpd_0

# Crear un bloque de libro-fpga:libro:conmutador_axi:1.0 con s_axi al PS por un AXI SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:conmutador_axi:1.0 conmutador_axi_0
set_property -dict [list CONFIG.C_S_AXI_DATA_WIDTH {32} CONFIG.C_S_AXI_ID_WIDTH {4}] $conmutador_axi_0

# Crear dos bloques de AXI DMA 7.1 sin Scatter-Gather de 16 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_0
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {16} CONFIG.S_AXIS_DATA_WIDTH {16}] $axidma_0

create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_1
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {16} CONFIG.S_AXIS_DATA_WIDTH {16}] $axidma_1

# Configurar los MM2S y S2MM de cada DMA
set_property -dict [list CONFIG.MM2S_S_AXI_DATA_WIDTH {32} CONFIG.MM2S_S_AXI_ID_WIDTH {4}] $axidma_0
set_property -dict [list CONFIG.S2MM_M_AXIS_DATA_WIDTH {32} CONFIG.S2MM_M_AXIS_TDATA_NUM_BYTES {4}] $axidma_1

# Crear los puertos externos para s_axis_x2 y s_axis_x3
create_bd_port -dir I -type axi s_axis_x2
create_bd_port -dir I -type axi s_axis_x3

# Crear los SmartConnect para conectar los DMA a S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:1.0 smartconnect_0
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32} CONFIG.M_AXI_DATA_WIDTH {32}] $smartconnect_0

# Crear el xlconcat para conectar las interrupciones de los DMA a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Asignar direcciones y validar el diseño
assign_bd_address [get_bd_cells conmutador_axi_0]
assign_bd_address [get_bd_cells axidma_0]
assign_bd_address [get_bd_cells axidma_1]

validate_bd_design
