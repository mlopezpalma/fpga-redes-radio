# Configurar parámetros del proyecto
set_param general.maxThreads 4

# Crear un nuevo bloque de diseño
create_bd_design -name kv260_design

# Agregar la IP zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.1.13 -name zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS7_FPD_PRESENT {1} CONFIG.M00_FPD_PRESENT {1}] $zynq_ultra_ps_e_0

# Agregar la IP M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:m_axi_hp:2.1.13 -name m_axi_hpm0_fpd_0
set_property -dict [list CONFIG.M_WIDTH {32} CONFIG.M_DEPTH {2048}] $m_axi_hpm0_fpd_0

# Agregar la IP pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:clocks:2.1.13 -name pl_clk0_0
set_property -dict [list CONFIG.FREQ_HZ {100000000}] $pl_clk0_0

# Agregar la IP libro-fpga:libro:soc_axi:1.0 (el SoC PicoRV32 de 19b)
create_bd_cell -type ip -vlnv libro-fpga:libro:soc_axi:1.0 -name soc_axi_0
set_property -dict [list CONFIG.SOC_AXI_ID {0}] $soc_axi_0

# Conectar la PS con el AXI SmartConnect
connect_bd_net [get_bd_pins soc_axi_0/s_axi] [get_bd_ports ps_saxi_aclk]
connect_bd_net [get_bd_pins soc_axi_0/s_axi] [get_bd_ports ps_saxi_mosi]
connect_bd_net [get_bd_pins soc_axi_0/s_axi] [get_bd_ports ps_saxi_miso]

# Conectar el aresetn de la PS
connect_bd_net [get_bd_pins soc_axi_0/s_axi_aresetn] [get_bd_ports ps_resetn]

# Agregar un AXI4-Stream Data FIFO de 512 palabras
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_stream_fifo:2.1.13 -name axi_stream_fifo_0
set_property -dict [list CONFIG.FIFO_DEPTH {512}] $axi_stream_fifo_0

# Conectar el m_axis_salida de la IP a la FIFO
connect_bd_net [get_bd_pins soc_axi_0/m_axis_salida] [get_bd_ports axi_mosi]

# Conectar la salida de la FIFO al puerto externo
connect_bd_net [get_bd_pins axi_stream_fifo_0/M_AXIS] [get_bd_ports axi_mosi]

# Asignar direcciones a los pines
assign_bd_address -net [get_bd_nets ps_saxi_aclk] [get_bd_addr_spaces ps_saxi_aclk 0]
assign_bd_address -net [get_bd_nets ps_saxi_mosi] [get_bd_addr_spaces ps_saxi_mosi 0]
assign_bd_address -net [get_bd_nets ps_saxi_miso] [get_bd_addr_spaces ps_saxi_miso 0]

# Validar el diseño
validate_bd_design

# Crear un nuevo proyecto en Vivado
create_project -name kv260_project -dir ./kv260_project -part xilinx.com:kv260_som:part0:1.4

# Abrir el proyecto creado (no es necesario abrirlo explícitamente, ya que se abre automáticamente)
set_property project.open_mode false $::env(VIVADO_PROJECT_DIR)/kv260_project/kv260_project.xpr

# Exportar el diseño a un archivo de proyecto
export_project -file ./kv260_project/kv260_design.xpr -vivado_version 2024.2
