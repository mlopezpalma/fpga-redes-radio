# Establecer las propiedades generales del proyecto
set_param general.maxThreads 4

# Crear un nuevo proyecto vacío con la parte correcta
create_project kv260_design.xpr -part xilinx.com:en-sdk:kv260:2.1

# Agregar la IP compuesta libro-fpga:libro:dpu_axi:1.0 desde el repositorio en ip_dir
add_ip -path {ip_dir} libro-fpga/libro/dpu_axi/1.0 dpu_axi_0

# Configurar las propiedades de la IP compuesta
set_property -dict [list CONFIG.C_M_AXI_DATA_WIDTH {32} CONFIG.C_S_AXI_DATA_WIDTH {128}] [get_bd_cells dpu_axi_0]

# Agregar la IP Zynq Ultra PS con aplicar preset de placa
add_ip -path {ip_dir} xilinx.com:zynq_ultra_ps_e:1.6 zynq_ultra_ps_e_0
apply_board_preset [get_bd_cells zynq_ultra_ps_e_0]

# Configurar las propiedades de la IP Zynq Ultra PS
set_property -dict [list CONFIG.PS7_M_AXI_DATA_WIDTH {32} CONFIG.C_S_AXI_HP0_DATA_WIDTH {128} CONFIG.C_S_AXI_HP1_DATA_WIDTH {128}] [get_bd_cells zynq_ultra_ps_e_0]

# Agregar reloj de 100 MHz
create_clock -name pl_clk0 -period {10.000}

# Agregar Clocking Wizard con salidas de 300 y 600 MHz
create_clocking_wizard -name cw_0 -ref_clock [get_bd_cells pl_clk0] \
    -clocks {cw_0_clk_0 {period {3.333}} cw_0_clk_1 {period {6.667}}}

# Agregar Processor System Reset por dominio
add_reset_protection -name psr_0 -reset_domain [get_bd_cells zynq_ultra_ps_e_0]

# Agregar AXI SmartConnect entre la IP compuesta y el PS
create_axi_smartconnect -name sc_hp0 -dest_port S_AXI_HP0_FPD \
    -src_port M_AXI_HPM0_FPD [get_bd_cells dpu_axi_0]
create_axi_smartconnect -name sc_hpc0 -dest_port S_AXI_HPC0_FPD \
    -src_port M_AXI_HPM0_FPD [get_bd_cells dpu_axi_0]

# Agregar SmartConnect entre los maestros y sus puertos HP o HPC
create_axi_smartconnect -name sc_dpu0_hp0 -dest_port M_AXI_DATA0 \
    -src_port S_AXI_HP0_FPD [get_bd_cells dpu_axi_0]
create_axi_smartconnect -name sc_dpu0_hpc0 -dest_port M_AXI_DATA1 \
    -src_port S_AXI_HPC0_FPD [get_bd_cells dpu_axi_0]

# Agregar SmartConnect entre los maestros y sus puertos INSTR
create_axi_smartconnect -name sc_dpu0_instr -dest_port M_AXI_INSTR \
    -src_port S_AXI_HP1_FPD [get_bd_cells dpu_axi_0]

# Conectar IRQ a pl_ps_irq0
connect_bd_net -net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins dpu_axi_0/irq]

# Asignar direcciones a los maestros que ven la DDR
assign_bd_address -offset 0x10000000 -range 0x20000000 [get_bd_cells dpu_axi_0]

# Validar el diseño sin avisos críticos
validate_bd_design -flow {Vivado Synthesis} -quiet

# Guardar el proyecto
save_project_as kv260_design.xpr
