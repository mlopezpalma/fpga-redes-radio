# 21a-pwm-axil: empaqueta el periférico como IP de Vivado (IP-XACT).
#   vivado -mode batch -source empaqueta.tcl -tclargs <repo de IP>
# No se ha ejecutado aquí (Vivado no se ha lanzado para este capítulo):
# comprobar en la placa (ver MEDIDAS.md).
set_param general.maxThreads 4
set aqui [file normalize [file dirname [info script]]]
set ip   [file normalize [lindex $argv 0]]
create_project -in_memory -part xck26-sfvc784-2LV-c
add_files [glob [file join $aqui .. rtl *.v]]
set_property top pwm_axil [current_fileset]
update_compile_order -fileset sources_1

# 1) componente IP-XACT (component.xml) desde el RTL: los puertos s_axi_*
#    se infieren como AXI4-Lite; clk, rst e irq por sus X_INTERFACE_*
ipx::package_project -root_dir $ip -vendor libro-fpga -library libro \
    -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name pwm_axil $nucleo
set_property version 1.0 $nucleo
set_property display_name "PWM de 4 canales AXI4-Lite (libro, 21a)" $nucleo

# 2) el mapa de registros, generado desde registros.yaml
source [file join $aqui registros.tcl]

# 3) cerrar: GUI de parámetros, comprobaciones y guardar
ipx::create_xgui_files $nucleo
ipx::update_checksums $nucleo
ipx::check_integrity $nucleo
ipx::save_core $nucleo
puts "IP en $ip: [get_property vlnv $nucleo]"
