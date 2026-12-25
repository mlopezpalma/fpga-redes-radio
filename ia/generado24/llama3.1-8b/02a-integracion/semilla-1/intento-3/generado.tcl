set_param general.maxThreads 4

# Leer argumentos de la línea de comandos
set repo_ip_dir [lindex $argv 0]
set out_dir [lindex $argv 1]

# Crear proyecto
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agregar board_part (directorio actual)
add_files -norecurse [file normalize "$repo_ip_dir/board/xilinx.com:kv260_som:part0:1.4"]

# Agregar diseño de bloques
add_files -norecurse $repo_ip_dir/kv260.xmp

# Configurar diseño de bloques
set_property -dict [list \
    CONFIG.PART {xck26-sfvc784-2LV-c} \
    CONFIG.M_AXI_HPM0_FPD_WIDTH {32} \
    CONFIG.pl_clk0_FREQ {100.000000} \
    CONFIG.pl_ps_irq0_ENABLE {1}] [get_bd_cells zynq_ultra_ps_e]

# Agregar proc_sys_reset
add_files -norecurse $repo_ip_dir/proc_sys_reset.xmp

# Agregar SmartConnect
add_files -norecurse $repo_ip_dir/SmartConnect.xmp

# Configurar libro-fpga:libro:mac_axi:1.0 como mac_0
apply_bd_automation -interface axi_master -name auto_pl_clk0 -type embedded -view_type Block -utilization max -instance_id's' [get_bd_cells mac_0]
apply_bd_automation -interface axi_lite -name auto_m00_axi_lite_s00_axi -type embedded -view_type Block -utilization max -instance_id's' [get_bd_cells mac_0]

# Agregar axi_dma
add_files -norecurse $repo_ip_dir/axi_dma.xmp

# Configurar axi_dma
set_property -dict [list \
    CONFIG.MM2S_DATA_WIDTH {32} \
    CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells axi_dma]

# Agregar axis_subset_converter
add_files -norecurse $repo_ip_dir/axis_subset_converter.xmp

# Configurar axis_subset_converter
set_property -dict [list \
    CONFIG.SUBSET_WIDTH {40}] [get_bd_cells axis_subset_converter]

# Agregar xlconcat
add_files -norecurse $repo_ip_dir/xlconcat.xmp

# Configurar xlconcat
set_property -dict [list \
    CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat]

# Asignar direcciones de memoria
assign_bd_address -interface axi_lite -addr 0x40000000 [get_bd_cells mac_0]
assign_bd_address -interface axi_master -addr 0x80000000 [get_bd_cells axi_dma]

# Validar diseño
validate_bd_design

# Guardar proyecto
save_bd_design

# Verificar que el diseño sea válido
if { [verify_bd_design] } {
    puts "Diseño válido"
} else {
    puts "Error en el diseño"
}
