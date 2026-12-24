# 22a-registrador-adc: empaqueta captura_adc como IP de Vivado (IP-XACT).
#   vivado -mode batch -source empaqueta.tcl -tclargs <repo de IP>
# ipx::package_project infiere s_axi_lite_* como AXI4-Lite por el nombre y
# M_AXIS, clk, rst e irq por sus X_INTERFACE_INFO; aquí se renombra la
# interfaz a S_AXI_LITE, se asocian reloj y reset, y se fija el mapa.
set_param general.maxThreads 4
set aqui [file normalize [file dirname [info script]]]
set ip   [file normalize [lindex $argv 0]]
create_project empaqueta [file join $ip .. empaqueta] \
    -part xck26-sfvc784-2LV-c -force
add_files [glob [file join $aqui .. rtl *.v]]
set_property top captura_adc [current_fileset]
update_compile_order -fileset sources_1

ipx::package_project -root_dir $ip -vendor libro-fpga -library libro \
    -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name captura_adc $nucleo
set_property version 1.0 $nucleo
set_property display_name "Registrador de ADC serie (libro, 22a)" $nucleo

# 1) interfaces: el nombre, el reloj de cada una y la polaridad del reset
set bi [ipx::get_bus_interfaces -quiet s_axi_lite -of_objects $nucleo]
if {[llength $bi]} { set_property name S_AXI_LITE $bi }
foreach busif {S_AXI_LITE M_AXIS} {
    ipx::associate_bus_interfaces -busif $busif -clock clk $nucleo
}
ipx::associate_bus_interfaces -clock clk -reset rst $nucleo
set r [ipx::get_bus_interfaces rst -of_objects $nucleo]
if {![llength [ipx::get_bus_parameters -quiet POLARITY -of_objects $r]]} {
    ipx::add_bus_parameter POLARITY $r
}
set_property value ACTIVE_HIGH [ipx::get_bus_parameters POLARITY -of_objects $r]

# 2) el mapa de memoria del esclavo: 8 registros de 32 bits (32 bytes)
set mm [ipx::get_memory_maps -quiet S_AXI_LITE -of_objects $nucleo]
if {![llength $mm]} {
    foreach v [ipx::get_memory_maps -quiet -of_objects $nucleo] {
        ipx::remove_memory_map [get_property name $v] $nucleo
    }
    set mm [ipx::add_memory_map S_AXI_LITE $nucleo]
}
set_property slave_memory_map_ref S_AXI_LITE \
    [ipx::get_bus_interfaces S_AXI_LITE -of_objects $nucleo]
foreach b [ipx::get_address_blocks -quiet -of_objects $mm] {
    ipx::remove_address_block [get_property name $b] $mm
}
set ab [ipx::add_address_block reg0 $mm]
set_property range 32 $ab
set_property width 32 $ab
set_property usage register $ab

# 3) cerrar: GUI de parámetros, comprobaciones y guardar
ipx::create_xgui_files $nucleo
ipx::update_checksums $nucleo
ipx::check_integrity $nucleo
ipx::save_core $nucleo
foreach b [ipx::get_bus_interfaces -of_objects $nucleo] {
    puts "IPX_INTERFAZ [get_property name $b] [get_property interface_mode $b]\
 [get_property abstraction_type_vlnv $b]"
}
puts "IPX_VLNV [get_property vlnv $nucleo]"
close_project
