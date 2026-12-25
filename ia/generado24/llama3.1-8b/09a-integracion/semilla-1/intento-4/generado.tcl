set_param general.maxThreads 4

# Obtener la carpeta del repositorio de IP y la de salida desde los argumentos
set ip_repo_path [lindex $argv 0]
set output_path [lindex $argv 1]

# Crear un proyecto para xck26-sfvc784-2LV-c con el componente de placa 'kv260_som'
create_project -name kv260_design -part xilinx.com:kv260_som:part0:1.4

# Abrir el diseño de bloques kv260 (debo crearlo manualmente)
create_bd_design -name kv260_design

# Agregar el preset de la placa (zynq_ultra_ps_e)
add_bd_cell -type ip zynq_ultra_ps_e_0

# Configurar M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.pl_clk0_FREQ {100.000000}]

# Habilitar pl_ps_irq0
set_property -dict [list CONFIG.pl_ps_irq0_ENABLE {1}]

# Agregar proc_sys_reset y SmartConnect
add_bd_cell -type ip proc_sys_reset_0
add_bd_cell -type ip smartconnect_0

# Agregar arbitro_0 (libro-fpga:libro:arbitro_axi:1.0)
apply_bd_automation -interface axi_ssi -name auto_axis_ssi -filter IPF_M_AXIS_STREAMING -param_name m_axis_streaming -param_instance axi_ssi_0
add_bd_cell -type ip libro_fpga:libro:arbitro_axi:1.0

# Conectar arbitro_0 a zynq_ultra_ps_e y proc_sys_reset
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins libro_fpga:libro:arbitro_axi:1.0/m_axis_streaming]
connect_bd_net [get_bd_pins libro_fpga:libro:arbitro_axi:1.0/aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins libro_fpga:libro:arbitro_axi:1.0/aresetn] [get_bd_pins proc_sys_reset_0/ext_reset_in]

# Agregar axi_gpio de dos canales de 4 bits
add_bd_cell -type ip xilinx.com:ip:axi_gpio_rtl:2.3

# Conectar S_AXI del GPIO en el mismo SmartConnect
apply_bd_automation -interface axi_ssi -name auto_axis_ssi -filter IPF_M_AXIS_STREAMING -param_name m_axis_streaming -param_instance axi_ssi_1
connect_bd_net [get_bd_pins libro_fpga:libro:arbitro_axi:1.0/s_axi] [get_bd_pins xilinx.com:ip:axi_gpio_rtl:2.3/S_AXI]

# Conectar conduits del árbitro
set req_conduit [get_bd_intf_pins libro_fpga:libro:arbitro_axi:1.0/m_axis_streaming_req]
set gnt_conduit [get_bd_intf_pins libro_fpga:libro:arbitro_axi:1.0/m_axis_streaming_gnt]

# Conectar canal 1 (salida) del GPIO a req
connect_bd_net [get_bd_pins xilinx.com:ip:axi_gpio_rtl:2.3/req] $req_conduit

# Conectar canal 2 (entrada) del GPIO a gnt
connect_bd_net [get_bd_pins xilinx.com:ip:axi_gpio_rtl:2.3/gnt] $gnt_conduit

# Asignar direcciones al GPIO
assign_bd_address -interface axi4 -addr 0x40000000 -size 32 [get_bd_intf_pins xilinx.com:ip:axi_gpio_rtl:2.3/S_AXI]

# Validar el diseño
validate_bd_design

# Guardar el proyecto
save_bd_design
