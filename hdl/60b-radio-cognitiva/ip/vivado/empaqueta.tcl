# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 60b-radio-cognitiva: empaqueta radio_cognitiva_axi como IP de Vivado (component.xml).
#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>
# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.
set_param general.maxThreads 4
set aqui [file normalize [file join [file dirname [info script]] ..]]
set ip_dir [file normalize [lindex $argv 0]]
create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c
add_files -norecurse [list [file join $aqui rtl/radio_cognitiva_ip.v] [file join $aqui rtl/radio_cognitiva_axi.v] [file join $aqui rtl/radio_cognitiva_fifo.v] [file join $aqui ../rtl/radio_cognitiva.v] [file join $aqui ../rtl/rasgos.v] [file join $aqui ../../../soluciones/28-e10-espectrometro/rtl/espectrometro.v] [file join $aqui ../../28a-fft/rtl/fft.v] [file join $aqui ../../60a-cfar/rtl/cfar.v] [file join $aqui ../../44a-ddc/rtl/ddc.v] [file join $aqui ../../43a-nco/rtl/nco.v] [file join $aqui ../../29a-cic/rtl/cic_dec.v] [file join $aqui ../../26a-fir/rtl/fir_ts.v] [file join $aqui ../../53a-mlp-mnist/rtl/mlp.v]]
add_files -norecurse [list [file join $aqui ../rtl/b1.hex] [file join $aqui ../rtl/b2.hex] [file join $aqui ../rtl/w1.hex] [file join $aqui ../rtl/w2.hex] [file join $aqui ../rtl/red.vh] [file join $aqui ../rtl/ddc_comp.hex] [file join $aqui ../rtl/tabla_cuarto.hex] [file join $aqui ../rtl/w8.hex] [file join $aqui ../rtl/w16.hex] [file join $aqui ../rtl/w32.hex] [file join $aqui ../rtl/w64.hex] [file join $aqui ../rtl/w128.hex]]
set_property file_type {Memory File} [get_files [list b1.hex b2.hex w1.hex w2.hex red.vh ddc_comp.hex tabla_cuarto.hex w8.hex w16.hex w32.hex w64.hex w128.hex]]
set_property top radio_cognitiva_axi [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip_dir -vendor libro-fpga -library libro -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name radio_cognitiva_axi $nucleo
set_property version 1.0 $nucleo
set_property display_name {Radio cognitiva (libro, 60b)} $nucleo
set_property description {Detección de canales ocupados (espectrómetro y CA-CFAR) y clasificación de su modulación (DDC, rasgos y red densa)} $nucleo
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
set c [ipx::add_field BARRE $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access write-only $c
set c [ipx::add_field IRQ_EN $r]
set_property bit_offset 1 $c
set_property bit_width 1 $c
set_property access read-write $c
set r [ipx::add_register ESTADO $ab]
set_property address_offset 0x08 $r
set_property size 32 $r
set c [ipx::add_field FIN $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set c [ipx::add_field DESB_OCU $r]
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
