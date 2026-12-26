set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project -name led_respira -part xck26-sfvc784-2LV-c -force

add_files [file normalize "${repo_ip}/board_part.xpr"] -fileset sources_1
add_files [file normalize "${repo_ip}/zynq_ultra_ps_e.rbf"] -fileset sources_1
add_files [file normalize "${repo_ip}/proc_sys_reset.bit"] -fileset sources_1

set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]

update_compile_order -fileset sources_1

create_bd_design -name kv260

make_bd_pins_external -design kv260 led_parpadeo
make_bd_pins_external -design kv260 led_respira

# Agregar bloques de la placa
add_bd_cell -from_library xilinx.com:board:kv260_som:part0:1.4 zynq_ultra_ps_e
set_property preset_name "M_AXI_HPM0_FPD_32bits" [get_bd_cells zynq_ultra_ps_e]
set_property pl_clk0_freq 100000000 [get_bd_cells zynq_ultra_ps_e]
set_property pl_ps_irq0_enabled true [get_bd_cells zynq_ultra_ps_e]

add_bd_cell -from_library xilinx.com:ip:proc_sys_reset:5.7 proc_sys_reset
set_property proc_sys_reset_reset_deassert_time 10000000 [get_bd_cells proc_sys_reset]

add_bd_cell -from_library xilinx.com:ip:smartconnect:2.0 SmartConnect

# Agregar IP led_respira_axi
add_bd_cell -from_library libro-fpga:libro:led_respira_axi:1.0 led_respira_0
set_property s_axi [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_pins led_respira_0/s_axi] [apply_bd_automation SmartConnect -fixup auto]
set_property aclk [get_bd_pins zynq_ultra_ps_e/pl_clk0] [get_bd_pins led_respira_0/aclk]
set_property aresetn [get_bd_pins proc_sys_reset/peripheral_aresetn] [get_bd_pins led_respira_0/aresetn]

# Asignar direcciones
assign_bd_address -interface axi [get_bd_addr_spaces zynq_ultra_ps_e/Data/Reg] {led_respira_0/s_axi 32'00000000}

validate_bd_design

save_bd_design

exit
