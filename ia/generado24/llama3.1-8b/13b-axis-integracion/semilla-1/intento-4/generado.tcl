# Establecer la ruta al repositorio de IP
set ip_dir "/path/a/tu/repositorio/ip/libro-fpga"

# Crear un nuevo diseño en Vivado
create_project -name KV260_Design -part xck26-sfvc784-2LV-c -force

# Establecer el número máximo de hilos para la síntesis y la implementación
set_param general.maxThreads 4

# Abrir el diseño de bloques
open_bd_design [get_files design_1.bd]

# Agregar la IP del zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:1.0 zynq_ultra_ps_e_0

set_property -dict [list CONFIG.PS_CLK_FREQ {100} CONFIG.APPLY_BOARD_PRESET {1}] [get_bd_cells zynq_ultra_ps_e_0]

# Agregar la IP del M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:M_AXI_HP0_FPD:2.1 M_AXI_HPM0_FPD_0

set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells M_AXI_HPM0_FPD_0]

# Agregar la IP del libro-fpga:libro:ganancia_axi:1.0 con s_axi al PS por un AXI SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:ganancia_axi:1.0 ganancia_axi_0

set_property -dict [list CONFIG.S_AXI {PS} CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {Processor System Reset}] [get_bd_cells ganancia_axi_0]

# Agregar la IP del AXI DMA 7.1 sin Scatter-Gather, de 16 bits de flujo
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0

set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {16} CONFIG.S_AXIS_S2MM_WIDTH {16}] [get_bd_cells axi_dma_0]

# Agregar la IP del xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Conectar los componentes
connect_bd_netlist

# Asignar direcciones a los componentes
assign_bd_address [get_bd_addr_segs M_AXI_HPM0_FPD/M_AXI_HPM0_FPD_S00_A09C000]

# Validar el diseño
validate_bd_design

# Imprimir un mensaje de confirmación
puts "Diseño creado con éxito"
