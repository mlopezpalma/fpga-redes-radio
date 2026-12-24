# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 39a-clarke-park: empaqueta clarke_park_axi como IP de Vivado (component.xml).
#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>
# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.
set_param general.maxThreads 4
set aqui [file normalize [file join [file dirname [info script]] ..]]
set ip_dir [file normalize [lindex $argv 0]]
create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c
add_files -norecurse [list [file join $aqui rtl/clarke_park_ip.v] [file join $aqui rtl/clarke_park_axi.v] [file join $aqui rtl/clarke_park_fifo.v] [file join $aqui ../../43b-cordic/rtl/cordic.v] [file join $aqui ../rtl/clarke_park.v]]
add_files -norecurse [list [file join $aqui ../rtl/cordic_atan.vh]]
set_property file_type {Memory File} [get_files [list cordic_atan.vh]]
set_property top clarke_park_axi [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip_dir -vendor libro-fpga -library libro -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name clarke_park_axi $nucleo
set_property version 1.0 $nucleo
set_property display_name {Transformadas de Clarke y Park con CORDIC (libro, 39a)} $nucleo
set_property description {Clarke por K y Park con el CORDIC de 43b; corrientes de 16 bits y ángulo eléctrico binario; id e iq de 18 bits} $nucleo
# el mapa de registros, como en el ip.yaml
set mm [ipx::add_memory_map s_axi $nucleo]
set_property slave_memory_map_ref s_axi [ipx::get_bus_interfaces s_axi -of_objects $nucleo]
set ab [ipx::add_address_block registros $mm]
set_property range 4096 $ab
set_property width 32 $ab
set r [ipx::add_register ID $ab]
set_property address_offset 0x00 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 32 $c
set_property access read-only $c
set r [ipx::add_register ESTADO $ab]
set_property address_offset 0x04 $r
set_property size 32 $r
set c [ipx::add_field OCUPACION $r]
set_property bit_offset 0 $c
set_property bit_width 6 $c
set_property access read-only $c
set c [ipx::add_field DESB $r]
set_property bit_offset 8 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
# el bloque reg0 que infiere el empaquetador sobra: el mapa es «registros»
foreach b [ipx::get_address_blocks -of_objects $mm] {
    if {[get_property NAME $b] ne "registros"} { ipx::remove_address_block [get_property NAME $b] $mm }
}
ipx::create_xgui_files $nucleo
ipx::update_checksums $nucleo
ipx::check_integrity $nucleo
ipx::save_core $nucleo
puts "IP en $ip_dir: [get_property vlnv $nucleo]"
