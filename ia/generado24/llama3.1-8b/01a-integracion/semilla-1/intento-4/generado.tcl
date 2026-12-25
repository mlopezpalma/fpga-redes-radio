set_param general.maxThreads 4

# Obtener la carpeta de repositorio IP y salida desde los argumentos
if {[llength $argv] < 2} {
    puts "Error: Debe proporcionar las carpetas del repositorio IP y salida como argumentos."
    exit 1
}
set ip_repo [file normalize [lindex $argv 0]]
set output_dir [file normalize [lindex $argv 1]]

# Crear un proyecto nuevo para el XCK26-SFVC784-2LV-C con la parte KV260_SOM
create_project -name kv260_design -part xck26-sfvc784-2lv-c -force

# Agregar el libro de la placa como componente del diseño
add_files -fileset sources_1 [glob -nocomplain $ip_repo/xilinx.com:kv260_som:part0:1.4/hw/kv260_som.xpfm]

# Agregar los componentes del diseño
add_files -fileset sources_1 [glob -nocomplain $ip_repo/proc_sys_reset/sysresetblock.v]
add_files -fileset sources_1 [glob -nocomplain $ip_repo/SmartConnect/smartconnect_v2_0_4.xci]

# Agregar el componente de la IP del led
add_files -fileset sources_1 [glob -nocomplain $ip_repo/libro-fpga:libro:led_respira_axi:1.0/led_respira_axi.xci]
create_bd_cell -type ip -vlnv libro-fpga:libro:led_respira_axi:1.0 led_respira_0

# Conectar el componente del led
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_100m -fixup run
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.CLKOUT2_USED {true}] [get_bd_cells auto_generated_mig7s_clk_wiz_100m]
apply_bd_automation -interface clk -name auto_generated_zynq_ultra_ps_e_pl_clk0 -fixup run
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.CLKOUT2_USED {true}] [get_bd_cells auto_generated_zynq_ultra_ps_e_pl_clk0]

# Conectar el componente del led a los componentes de la placa
connect_bd_net [get_bd_pins auto_generated_mig7s_clk_wiz_100m/clk] [get_bd_pins auto_generated_zynq_ultra_ps_e_pl_clk0/pl_clk0]
connect_bd_net [get_bd_pins auto_generated_mig7s_clk_wiz_100m/resetn] [get_bd_pins zynq_ultra_ps_e/peripheral_aresetn]
apply_bd_automation -interface s_axi -name led_respira_0_s_axi -fixup run
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32}] [get_bd_cells led_respira_0_s_axi]

# Conectar el componente del led a los componentes de la placa
apply_bd_automation -interface s_axi -name auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD -fixup run
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32}] [get_bd_cells auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_aclk] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/aclk]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_arvalid] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/arvalid]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_awvalid] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/awvalid]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_bready] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/bready]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_araddr] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/araddr]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_awaddr] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/awaddr]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_wdata] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/wdata]
connect_bd_net [get_bd_pins led_respira_0_s_axi/s_axi_bvalid] [get_bd_pins auto_generated_zynq_ultra_ps_e_M_AXI_HPM0_FPD/bvalid]

# Agregar los puertos de salida
make_bd_pins_external -pin_name {led_parpadeo} -dir O
make_bd_pins_external -pin_name {led_respira} -dir O

# Asignar direcciones
assign_bd_address [get_bd_addr_spaces zynq_ultra_ps_e/Data/REG/zynq_ultra_ps_e_S_AXI_LITE/MemBase -range 0x00000000 -size 0x00010000]
assign_bd_address [get_bd_addr_spaces led_respira_0/Data/REG/led_respira_axi/MemBase -range 0x01000000 -size 0x00010000]

# Validar el diseño
validate_bd_design

# Guardar el diseño
save_bd_design -force
