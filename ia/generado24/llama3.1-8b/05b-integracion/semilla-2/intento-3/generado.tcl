set_param general.maxThreads 4

# Obtener las rutas de los repositorios y la carpeta de salida
set repo_ip [lindex $argv 0]
set repo_out [lindex $argv 1]

# Crear un nuevo proyecto para xck26-sfvc784-2LV-c con el board_part correspondiente
create_project -name kv260_design -part xck26-sfvc784-2LV-c

# Abrir el diseño de bloques para la placa KV260 (si no existe, se crea uno vacío)
if { [file exists ./kv260/design.bd] } {
    open_bd_design ./kv260/design.bd
} else {
    create_bd_design -name design -project_root ./kv260
}

# Agregar zynq_ultra_ps_e con los parámetros adecuados
apply_bd_automation -interface clk -name auto_clk_wiz -type embedded_clkin -filter ON [get_bd_cells /pl_clk0]
apply_bd_automation -interface reset -name auto_reset_wiz -type simple_reset -filter ON [get_bd_cells /proc_sys_reset]

# Agregar SmartConnect y configurarlo para el lazo de validación
apply_bd_automation -interface smartconnect -name auto_con1 -type hls_smartconnect -filter ON [get_bd_cells /pl_clk0]
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.pl_clk0_FREQ {100.000000}] [get_bd_cells /zynq_ultra_ps_e]

# Agregar fifo_sinc_0 con el libro-fpga de la IP
apply_bd_automation -interface smartconnect -name auto_con2 -type hls_smartconnect -filter ON [get_bd_cells /fifo_sinc_0]
set_property -dict [list CONFIG.s_axi {M_AXI_HPM0_FPD}] [get_bd_cells /fifo_sinc_0]

# Configurar el fifo_sinc_0 con los parámetros adecuados
apply_bd_automation -interface smartconnect -name auto_con3 -type hls_smartconnect -filter ON [get_bd_cells /fifo_sinc_0]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {peripheral_aresetn}] [get_bd_cells /fifo_sinc_0]

# Agregar un axis_data_fifo para el lazo de validación
apply_bd_automation -interface smartconnect -name auto_con4 -type hls_smartconnect -filter ON [get_bd_cells /axis_data_fifo]
set_property -dict [list CONFIG.M_AXIS {s_axis_x}] [get_bd_cells /axis_data_fifo]

# Asignar direcciones a los componentes
assign_bd_address

# Validar el diseño de bloques
validate_bd_design

# Guardar el proyecto sin generar un bitstream
write_bd_tcl ./kv260/design.tcl
