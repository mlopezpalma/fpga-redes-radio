# Crear un nuevo proyecto
create_project -name kv260_som_design -dir ./kv260_som_design

# Setear parámetros generales
set_param general.maxThreads 4

# Abrir el bloque zynq_ultra_ps_e con el preset de la placa
open_bd_design ./kv260_som_design/project/bd/zynq_ultra_ps_e.bd
set_bd_root_part xilinx.com:kv260_som:part0:1.4

# Configurar el reloj principal y la interrupción del PS
set_property -dict [list CONFIG.PL_CLK0_FREQ {100000000} CONFIG.PL_PS_IRQ0 {1}] [get_bd_cells zynq_ultra_ps_e]

# Crear un bloque de reset
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0 proc_sys_reset

# Crear conexiones entre el PS y los esclavos AXI4-Lite
smartconnect -from [get_bd_pins zynq_ultra_ps_e/S_AXI_FPD] -to [get_bd_pins libro_fpga::libro::rx_axis_axi_0/M_AXI]
smartconnect -from [get_bd_pins zynq_ultra_ps_e/S_AXI_LITE] -to [get_bd_pins libro_fpga::libro::rx_axis_axi_0/s_axi]

# Crear un bloque de DMA sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_r5:2.1 axi_dma

# Configurar el DMA para solo S2MM
set_property -dict [list CONFIG.S2MM {1}] [get_bd_cells axi_dma]

# Crear conexiones entre el DMA y el PS
smartconnect -from [get_bd_pins zynq_ultra_ps_e/S_AXI_HP0_FPD] -to [get_bd_pins axi_dma/M_AXI_S2MM]
smartconnect -from [get_bd_pins axi_dma/S_AXI_LITE] -to [get_bd_pins libro_fpga::libro::rx_axis_axi_0/s_axi]

# Crear un bloque de concatenación para la interrupción del DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat

# Configurar el concatenador para la interrupción del PS
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat]
smartconnect -from [get_bd_pins axi_dma/s2mm_introut] -to [get_bd_pins xlconcat/DIN_a]

# Crear conexiones entre el m_axis de la IP y el DMA
smartconnect -from [get_bd_pins libro_fpga::libro::rx_axis_axi_0/m_axis] -to [get_bd_pins axi_dma/S_AXIS_S2MM]

# Sellar los conduits a puertos externos
set_property -dict [list CONFIG.PIN_NUM {1}] [get_bd_cells libro_fpga::libro::rx_axis_axi_0]
assign_bd_address libro_fpga::libro::rx_axis_axi_0

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e -runs {synth} -lint only_critical warning
