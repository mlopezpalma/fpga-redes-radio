# Configurar el número máximo de hilos a utilizar
set_param general.maxThreads 4

# Abrir la plataforma Kria KV260
open_bd_design -quiet { [get_property "path" [get_files -of_objects [get_filesets sources_1] sources_1.bd]] }

# Agregar la IP libro-fpga:libro:svpwm_axi:1.0 a partir del repositorio pasado como argumento
add_ip -module svpwm_axi -name svpwm_axi_0

# Configurar el repositorio
set REPO $1

# Agregar la IP PS zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.2 -path /xilinx_com/zynq_ultra_ps_e/1.2 ps

# Configurar M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells ps]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.pl_clk0_FREQ {100} CONFIG.pl_clk0_HZ {100000000}] [get_bd_cells ps]

# Agregar la IP AXI4-Stream FIFO (axi_fifo_mm_s)
add_ip -module axi_fifo_mm_s -name axi_fifo_mm_s_0

# Conectar la salida de transmisión AXI_STR_TXD a s_axis_v de la IP
connect_bd_net [get_bd_pins svpwm_axi_0/s_axis_aclk] [get_bd_pins ps/M_AXI_HPM0_FPD_ACLK]
connect_bd_net [get_bd_pins axi_fifo_mm_s_0/axi_str_txd] [get_bd_pins svpwm_axi_0/m_axis_c]

# Agregar los esclavos AXI4-Lite de las dos IP por una SmartConnect
add_ip -module smartconnect -name smartconnect_0
set_property -dict [list CONFIG.S00_AXI_BASEADDR {0x40000000}] [get_bd_cells svpwm_axi_0]
set_property -dict [list CONFIG.M00_AXI_BASEADDR {0x40001000}] [get_bd_cells axi_fifo_mm_s_0]

# Conectar los esclavos AXI4-Lite
connect_bd_net [get_bd_pins smartconnect_0/S00_AXI_ACLK] [get_bd_pins svpwm_axi_0/s_axis_aclk]
connect_bd_net [get_bd_pins smartconnect_0/M00_AXI_ACLK] [get_bd_pins axi_fifo_mm_s_0/axi_str_txd]

# Agregar el reset por un Processor System Reset (apply_bd_automation)
add_ip -module proc_sys_reset -name ps7_reset_0
set_property -dict [list CONFIG.PS_SIR {1}] [get_bd_cells svpwm_axi_0]
connect_bd_net [get_bd_pins ps7_reset_0/ps7_srst_rst_l] [get_bd_pins smartconnect_0/S00_AXI_ARESETN]

# Agregar las interrupciones pwm_a, pwm_b y pwm_c a puertos externos
add_port -name pwm_a -type clk -direction input -width 1
add_port -name pwm_b -type clk -direction input -width 1
add_port -name pwm_c -type clk -direction input -width 1

# Conectar las interrupciones
connect_bd_net [get_bd_pins svpwm_axi_0/pwm_a] [get_bd_ports pwm_a]
connect_bd_net [get_bd_pins svpwm_axi_0/pwm_b] [get_bd_ports pwm_b]
connect_bd_net [get_bd_pins svpwm_axi_0/pwm_c] [get_bd_ports pwm_c]

# Agregar la interrupción irq de la IP y la del FIFO a pl_ps_irq0 por un xlconcat
add_ip -module xlconcat -name xlconcat_0

# Conectar las interrupciones
connect_bd_net [get_bd_pins svpwm_axi_0/irq] [get_bd_pins xlconcat_0/I1]
connect_bd_net [get_bd_pins axi_fifo_mm_s_0/m_axis_c] [get_bd_pins xlconcat_0/I2]

# Asignar la dirección del puerto externo m_axis_c
assign_bd_address -target_name {xlconcat_0/In0} -bdname {board_design} -interface {aximm}

# Validar el diseño sin errores
validate_bd_design

close_bd_design
