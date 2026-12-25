# Abrir o crear el proyecto
open_project -set_name kv260_som_design

# Configuración inicial
set_param general.maxThreads 4

# Crear el diseño de bloques
create_bd_design -name "design_1"

# Crear el bloque zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.1.13 zynq_ultra_ps_e_0

# Configuración del bloque zynq_ultra_ps_e
set_property -dict [list \
  CONFIG.PS_MASTER_AXI_ID {0x00000001} \
  CONFIG.M_AXI_HPM0_FPD_WIDTH {32} \
] $zynq_ultra_ps_e_0

# Crear el bloque proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.1 proc_sys_reset_0

# Configuración del bloque proc_sys_reset
set_property -dict [list \
  CONFIG.PS_SINGLESPEED {true} \
] $proc_sys_reset_0

# Crear el bloque smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.1 smartconnect_0

# Configuración del bloque smartconnect
set_property -dict [list \
  CONFIG.PS_SINGLESPEED {true} \
] $smartconnect_0

# Crear la IP libro-fpga:libro:mac_doble_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:mac_doble_axi:1.0 mac_doble_axi_0

# Configuración de la IP libro-fpga:libro:mac_doble_axi:1.0
set_property -dict [list \
  CONFIG.S_AXIS_TRIO_WIDTH {24} \
  CONFIG.M_AXIS_Y_WIDTH {16} \
] $mac_doble_axi_0

# Crear el bloque axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:2.23.1 axi_dma_0

# Configuración del bloque axi_dma
set_property -dict [list \
  CONFIG.MM2S_WIDTH {32} \
  CONFIG.S2MM_WIDTH {16} \
] $axi_dma_0

# Crear el bloque axis_subset_converter para MM2S
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1.13 axis_subset_converter_0

# Configuración del bloque axis_subset_converter
set_property -dict [list \
  CONFIG.S_AXIS_TRIO_WIDTH {24} \
  CONFIG.M_AXIS_MM2S_WIDTH {32} \
] $axis_subset_converter_0

# Crear el bloque axis_subset_converter para S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1.13 axis_subset_converter_1

# Configuración del bloque axis_subset_converter
set_property -dict [list \
  CONFIG.M_AXIS_Y_WIDTH {16} \
  CONFIG.S_AXIS_S2MM_WIDTH {32} \
] $axis_subset_converter_1

# Crear el bloque xlconcat para interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.13 xlconcat_0

# Configuración del bloque xlconcat
set_property -dict [list \
  CONFIG.NUM_PORTS {4} \
] $xlconcat_0

# Conectar los bloques
connect_bd_netlist

# Asignar direcciones a los bloques
assign_bd_address -net M_AXI_MM2S -range 0x00000000 -base 0x40000000
assign_bd_address -net S_AXI_HP0_FPD -range 0x00010000 -base 0x80000000

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -lint only_critical_warnings -lint_only_critical_warnings true
