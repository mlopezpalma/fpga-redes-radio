set_param general.maxThreads 4

# Obtener los argumentos de la línea de comandos
set repo_dir [lindex $argv 0]
set out_dir [lindex $argv 1]

# Verificar que los directorios existan
if {![file exists $repo_dir]} {
    puts "Error: El directorio de repositorio '$repo_dir' no existe."
    exit 1
}
if {![file exists $out_dir]} {
    puts "Error: El directorio de salida '$out_dir' no existe."
    exit 1
}

# Crear un proyecto nuevo
create_project -name kv260_design -part xck26-sfvc784-2LV-c

# Agregar el diseño de bloques kv260
add_files [glob -nocomplain -directory $repo_dir "kv260/*.v"]

# Agregar los componentes del sistema de la placa
add_board_part -library xilinx.com -part kv260_som -revision 1.4

# Agregar los bloques necesarios
add_bd_cell -type ip -reference {zynq_ultra_ps_e} zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_clk0_FREQ_HZ {100000000}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_ps_irq0_ENABLE {1}] [get_bd_cells zynq_ultra_ps_e_0]

add_bd_cell -type ip -reference {proc_sys_reset} proc_sys_reset_0

# Agregar el bloque SmartConnect
add_bd_cell -type ip -reference {SmartConnect} smartconnect_0
set_property -dict [list CONFIG.SCL {pl_clk0}] [get_bd_cells smartconnect_0]
set_property -dict [list CONFIG.pl_ps_irq0_ENABLE {1}] [get_bd_cells smartconnect_0]

# Agregar el bloque led_respira_axi
add_ip_files -quiet -dir $repo_dir libro-fpga:libro:led_respira_axi:1.0

# Conectar el bloque led_respira_axi a la placa
apply_bd_automation -interface aximm -type ip -reference {SmartConnect} smartconnect_0 -view_type Block -view_name M_AXI_HPM0_FPD - hier_block_name led_respira_0_saxi

# Conectar el bloque led_respira_axi a la placa
apply_bd_automation -interface clk -type ip -reference {SmartConnect} smartconnect_0 -view_type Block -view_name ACLK - hier_block_name led_respira_0_aclk

# Conectar el bloque led_respira_axi a la placa
apply_bd_automation -interface rst -type ip -reference {proc_sys_reset} proc_sys_reset_0 -view_type Block -view_name PERIP_ARESETN - hier_block_name led_respira_0_aresetn

# Sacar los pines de salida del bloque led_respira_axi
make_bd_pins_external -design kv260_design -interface {led_parpadeo_out led_respira_out}

# Asignar direcciones al bloque led_respira_axi
assign_bd_address -interface aximm -offset 0x40000000 [get_bd_cells led_respira_0]

# Validar el diseño
validate_bd_design

# Guardar el diseño sin síntesis ni bitstream
write_bd_tcl -force kv260_design.tcl
