# Configura el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga la plataforma
create_project -name kv260_design -part xck26-sfvc784-2LV-c -platform xilinx.com:kv260_som:part0:1.4

# Agrega el libro-fpga:libro:svpwm_axi:1.0 a la ruta de búsqueda
add_files -norecurse [glob -nocomplain $env(DESARROLLO)/libro-fpga/libro/svpwm_axi/v1_0/*]

# Crea un bloque PS con el preset de la placa
create_bd_design -name ps_block
apply_bd_automation -interface clk -name auto_clk_wiz_ps7 -filter PS7_CLK_WIZARD_PS7

# Configura el M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}]

# Configura la frecuencia de pl_clk0 a 100 MHz
set_property -dict [list CONFIG.CLK_FREQ {100.000000}] -object $ps_block/pl_clk0

# Crea un bloque AXI4-Stream FIFO con una salida de transmisión que va a s_axis_v de la IP
create_bd_design -name axi_fifo_mm_s
apply_bd_automation -interface clk -name auto_axi_fifo -filter AXI_FIFO

# Conecta la salida de transmisión del FIFO a s_axis_v de la IP
connect_bd_net [get_bd_pins ps_block/s_axis_a] [get_bd_pins svpwm_axi/s_axis]

# Crea un puerto externo para m_axis_c
create_bd_port -dir O -type axi4 [get_bd_intf_pins svpwm_axi/m_axis_c]

# Conecta m_axis_c a el puerto externo
connect_bd_net [get_bd_pins svpwm_axi/m_axis_c] [get_bd_ports m_axis_c]

# Crea una SmartConnect para conectar los esclavos AXI4-Lite de las dos IP
create_bd_design -name smartconnect
apply_bd_automation -interface axi4lite -name auto_axi4lite -filter AXI4LITE

# Conecta la SmartConnect a los esclavos AXI4-Lite de las dos IP
connect_bd_net [get_bd_pins svpwm_axi/m_axis_c] [get_bd_intf_pins smartconnect/m_axis]
connect_bd_net [get_bd_pins axi_fifo_mm_s/s_axis_v] [get_bd_intf_pins smartconnect/s_axis]

# Crea un Processor System Reset para el reset de la IP
create_bd_design -name ps_reset
apply_bd_automation -interface rst -name auto_rst_ps7 -filter PS7_RST_WIZARD_PS7

# Conecta el reset de la IP a el Processor System Reset
connect_bd_net [get_bd_pins svpwm_axi/rst_n] [get_bd_intf_pins ps_reset/ps7_rst_n]

# Crea una xlconcat para combinar las interrupciones irq de la IP y del FIFO
create_bd_design -name xlconcat
apply_bd_automation -interface interrupt -name auto_interrupt -filter INTERRUPT

# Conecta el xlconcat a las interrupciones irq de la IP y del FIFO
connect_bd_net [get_bd_pins svpwm_axi/irq] [get_bd_intf_pins xlconcat/irq]
connect_bd_net [get_bd_pins axi_fifo_mm_s/irq] [get_bd_intf_pins xlconcat/irq]

# Conecta el xlconcat a pl_ps_irq0
connect_bd_net [get_bd_intf_pins xlconcat/interrupt] [get_bd_ports pl_ps_irq0]

# Asigna direcciones a los bloques
assign_bd_address -tree {ps_block ps_reset svpwm_axi axi_fifo_mm_s}

# Valida el diseño sin errores
validate_bd_design
