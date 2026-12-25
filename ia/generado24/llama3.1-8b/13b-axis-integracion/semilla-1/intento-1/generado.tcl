# Establecer la versión del software de hardware y el nombre del proyecto
set_project_name "KV260_Design"
set_project_version "1.0"

# Establecer la ruta al repositorio de IP
set ip_dir "/path/a/tu/repositorio/ip/libro-fpga"

# Crear un nuevo diseño en Vivado
create_project -name $project_name -part xck26-sfvc784-2LV-c -force

# Establecer el número máximo de hilos para la síntesis y la implementación
set_param general.maxThreads 4

# Agregar la IP del zynq_ultra_ps_e con apply_board_preset
add_ip -path "/xilinx/2024.2/data/ip" -name "zynq_ultra_ps_e" -version "1.0" -dir "/designs/$project_name/design_1"

set_property -dict [list CONFIG.PS_CLK_FREQ {100} CONFIG.APPLY_BOARD_PRESET {1}] [get_ips zynq_ultra_ps_e]

# Agregar la IP del M_AXI_HPM0_FPD de 32 bits
add_ip -path "/xilinx/2024.2/data/ip" -name "M_AXI_HPM0_FPD" -version "1.0" -dir "/designs/$project_name/design_1"

set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_ips M_AXI_HPM0_FPD]

# Agregar la IP del libro-fpga:libro:ganancia_axi:1.0 con s_axi al PS por un AXI SmartConnect
add_ip -path "$ip_dir" -name "ganancia_axi" -version "1.0" -dir "/designs/$project_name/design_1"

set_property -dict [list CONFIG.S_AXI {PS} CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {Processor System Reset}] [get_ips ganancia_axi]

# Agregar la IP del AXI DMA 7.1 sin Scatter-Gather, de 16 bits de flujo
add_ip -path "/xilinx/2024.2/data/ip" -name "axi_dma" -version "7.1" -dir "/designs/$project_name/design_1"

set_property -dict [list CONFIG.M_AXIS_MM2S_WIDTH {16} CONFIG.S_AXIS_S2MM_WIDTH {16}] [get_ips axi_dma]

# Agregar la IP del M_AXI_HP0_FPD del PS por otro SmartConnect
add_ip -path "/xilinx/2024.2/data/ip" -name "M_AXI_HP0_FPD" -version "1.0" -dir "/designs/$project_name/design_1"

set_property -dict [list CONFIG.M_AXI_HP0_FPD_WIDTH {32}] [get_ips M_AXI_HP0_FPD]

# Agregar la IP del xlconcat
add_ip -path "/xilinx/2024.2/data/ip" -name "xlconcat" -version "1.0" -dir "/designs/$project_name/design_1"

# Conectar los componentes
connect_bd_netlist

# Asignar direcciones a los componentes
assign_bd_address [get_bd_addr_segs M_AXI_HPM0_FPD/M_AXI_HPM0_FPD_S00_A09C000]

# Validar el diseño
validate_bd_design

# Imprimir un mensaje de confirmación
puts "Diseño creado con éxito"
