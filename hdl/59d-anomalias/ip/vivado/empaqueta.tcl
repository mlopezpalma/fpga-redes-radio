# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 59d-anomalias: empaqueta anomalias_axi como IP de Vivado (component.xml).
#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>
# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.
set_param general.maxThreads 4
set aqui [file normalize [file join [file dirname [info script]] ..]]
set ip_dir [file normalize [lindex $argv 0]]
create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c
add_files -norecurse [list [file join $aqui rtl/anomalias_ip.v] [file join $aqui rtl/anomalias_axi.v] [file join $aqui rtl/anomalias_fifo.v] [file join $aqui ../../40b-kalman/rtl/kalman.v] [file join $aqui ../../31c-clasificador/rtl/clasificador.v] [file join $aqui ../rtl/anomalias.v]]
add_files -norecurse [list [file join $aqui ../rtl/pesos1.hex] [file join $aqui ../rtl/pesos2.hex] [file join $aqui ../rtl/sesgos1.hex] [file join $aqui ../rtl/sesgos2.hex] [file join $aqui ../rtl/red.vh]]
set_property file_type {Memory File} [get_files [list pesos1.hex pesos2.hex sesgos1.hex sesgos2.hex red.vh]]
set_property top anomalias_axi [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip_dir -vendor libro-fpga -library libro -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name anomalias_axi $nucleo
set_property version 1.0 $nucleo
set_property display_name {Detector de anomalías de un robot (libro, 59d)} $nucleo
set_property description {Kalman de 40b, residuo y clasificador de 31c por tramas de 64 muestras; IMU, residuo y clase por AXI4-Stream} $nucleo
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
set r [ipx::add_register CTRL $ab]
set_property address_offset 0x04 $r
set_property size 32 $r
set c [ipx::add_field IRQ_EN $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set r [ipx::add_register ESTADO $ab]
set_property address_offset 0x08 $r
set_property size 32 $r
set c [ipx::add_field TRAMA $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set c [ipx::add_field DESB_RES $r]
set_property bit_offset 1 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set c [ipx::add_field DESB_CLS $r]
set_property bit_offset 2 $c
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
