# Establecer parámetros generales
set_param general.maxThreads 4

# Crear un bloque Zynq UltraPS
create_bd_design -name zynq_ultra_ps_e -part xilinx.com:kv260_som:part0:1.4

# Configurar el Zynq UltraPS con el preset de la placa
set_property -dict [list \
  CONFIG.PS7_M_AXI_HPM0_FPD_WIDTH {32} \
  CONFIG.pl_clk0 {100} \
] $design.name zynq_ultra_ps_e

# Crear un bloque para resetear el sistema
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0 proc_sys_reset

# Conectar el PS con los esclavos AXI4-Lite
create_bd_intf_ip -name M_AXI_HPM0_FPD -type axi4
set_property -dict [list \
  CONFIG.M_AXI_HPM0_FPD_WIDTH {32} \
] $design.name M_AXI_HPM0_FPD

# Crear un bloque de interrupción
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Crear un bloque DMA sin Scatter Gather
create_bd_ip -name axi_dma_0 -library ip_vendors/axi_dma
set_property -dict [list \
  CONFIG.MM2S_DATA_WIDTH {64} \
  CONFIG.S2MM_DATA_WIDTH {16} \
] $design.name axi_dma_0

# Crear un bloque de conversión de bytes
create_bd_ip -name axis_subset_converter_0 -library ip_vendors/axis_subset_converter
set_property -dict [list \
  CONFIG.M_AXIS_TDATA_WIDTH {8} \
  CONFIG.S_AXIS_TDATA_WIDTH {6} \
] $design.name axis_subset_converter_0

# Crear un bloque de FIFO
create_bd_ip -name axis_data_fifo_0 -library ip_vendors/axis_data_fifo
set_property -dict [list \
  CONFIG.M_AXIS_TDATA_WIDTH {64} \
  CONFIG.S_AXIS_TDATA_WIDTH {8} \
] $design.name axis_data_fifo_0

# Crear un bloque de libro-fpga:libro:cfar_axi:1.0
create_bd_ip -name cfar_axi_0 -library libro-fpga:libro:cfar_axi:1.0
set_property -dict [list \
  CONFIG.s_axis_esp_WIDTH {48} \
  CONFIG.m_axis_det_WIDTH {8} \
  CONFIG.m_axis_ocu_WIDTH {16} \
] $design.name cfar_axi_0

# Conectar los bloques entre sí
connect_bd_netlist -net M_AXI_HPM0_FPD_M_AXI_MM2S [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
connect_bd_netlist -net S_AXI_HP0_FPD_M_AXI_S2MM [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Conectar el PS con los esclavos AXI4-Lite
set_property -dict [list \
  CONFIG.S_AXI_HP0_FPD_WIDTH {32} \
] $design.name M_AXI_HPM0_FPD

# Conectar el DMA y la conversión de bytes
connect_bd_netlist -net s_axis_esp [get_bd_intf_pins cfar_axi_0/s_axis_esp]
connect_bd_netlist -net m_axis_ocu [get_bd_intf_pins cfar_axi_0/m_axis_ocu]

# Conectar el FIFO y el puerto externo
set_property -dict [list \
  CONFIG.M_AXIS_TDATA_WIDTH {64} \
] $design.name axis_data_fifo_0

# Conectar las interrupciones
connect_bd_netlist -net pl_ps_irq0 [get_bd_intf_pins xlconcat_0/I]

# Asignar direcciones a los bloques
assign_bd_address -interface s_axi -base 0x40000000 $design.name M_AXI_HPM0_FPD

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design $design.name -lint only_criticalwarnings

# Mostrar el diseño en la consola de Vivado
report bd -file $design.name.bd
