set_param general.maxThreads 4

# Cargar el repositorio de la IP
create_project -force libro_fpga_design libro_fpga.ip_catalog -part xck26-sfvc784-2LV-c

# Agregar la placa con el preset
set board "xilinx.com:kv260_som:part0:1.4"
exec [file join $board path] board.tcl

# Agregar la IP libro-fpga:libro:svpwm_axi:1.0
create_ip -name svpwm_axi -vendor libro-fpga -library libro -version 1.0 -project_design libro_fpga_design -module_name svpwm_axi_0

# Configurar la IP svpwm_axi
set_property -dict [list CONFIG.PRESET {kv260_som_preset}] [get_ips svpwm_axi_0]
set_property -dict [list CONFIG.S_AXIS_WIDTH {32} CONFIG.M_AXIS_WIDTH {32}] [get_ips svpwm_axi_0]

# Agregar la IP PS zynq_ultra_ps_e
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7

# Configurar la IP PS
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {1024} CONFIG.PS_S_AXI_ADDR_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e]

# Agregar el M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_hp_m0_fpd:2.1

# Configurar el M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32} CONFIG.S_AXIS_DATA_WIDTH {32}] [get_bd_cells axi_hp_m0_fpd]

# Agregar la IP AXI4-Stream FIFO (axi_fifo_mm_s)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_fifo_mm_s:2.1

# Configurar la IP FIFO
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {32} CONFIG.M_AXIS_DATA_WIDTH {32}] [get_bd_cells axi_fifo_mm_s]

# Agregar los esclavos AXI4-Lite de las dos IP por una SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1

# Configurar la SmartConnect
set_property -dict [list CONFIG.SLAVE_PORT {svpwm_axi_0/S_AXIS} CONFIG.MASTER_PORT {axi_hp_m0_fpd/M_AXI_HPM0_FPD}] [get_bd_cells smartconnect]

# Agregar los reset por un Processor System Reset (apply_bd_automation)
apply_bd_automation -interface clk -name auto_rst_clk_wiz_0 -filter IP_CLK_WIZARD
apply_bd_automation -interface rst -name auto_rst_clk_wiz_0 -filter IP_CLK_WIZARD

# Agregar los puertos externos
create_bd_port -dir O -type axi_pwm_a 1
create_bd_port -dir O -type axi_pwm_b 1
create_bd_port -dir O -type axi_pwm_c 1

# Configurar la interrupción irq de la IP y la del FIFO a pl_ps_irq0 por un xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1

# Configurar la xlconcat
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat]

# Asignar las direcciones de los puertos externos
assign_bd_address -interface axi_pwm_a 0x40000000
assign_bd_address -interface axi_pwm_b 0x40001000
assign_bd_address -interface axi_pwm_c 0x40002000

# Configurar la frecuencia del reloj pl_clk0 a 100 MHz
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_cells zynq_ultra_ps_e]

# Conectar el FIFO a la IP svpwm_axi
connect_bd_port -net s_axis_v_1/s_axis_t to [get_bd_ports svpwm_axi_0/S_AXIS_T]
connect_bd_net -net m_axis_c_1/m_axis_t to [get_bd_ports m_axis_c]

# Validar el diseño sin errores
validate_bd_design

# Exportar el diseño
export_design -flow vivado -language verilog -name libro_fpga_design
