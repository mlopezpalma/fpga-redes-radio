# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 52a-sistolico: empaqueta sistolico_axi como IP de Vivado (component.xml).
#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>
# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.
set_param general.maxThreads 4
set aqui [file normalize [file join [file dirname [info script]] ..]]
set ip_dir [file normalize [lindex $argv 0]]
create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c
add_files -norecurse [list [file join $aqui rtl/sistolico_ip.v] [file join $aqui rtl/sistolico_axi.v] [file join $aqui rtl/sistolico_fifo.v] [file join $aqui ../rtl/sistolico.v]]
set_property top sistolico_axi [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip_dir -vendor libro-fpga -library libro -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name sistolico_axi $nucleo
set_property version 1.0 $nucleo
set_property display_name {Array sistólico 4 × 4 de enteros de 8 bits (libro, 52a)} $nucleo
set_property description {Array sistólico N × N estacionario en salidas para C = A·B; columnas, filas y C por AXI4-Stream} $nucleo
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
set r [ipx::add_register FORMA $ab]
set_property address_offset 0x04 $r
set_property size 32 $r
set c [ipx::add_field N $r]
set_property bit_offset 0 $c
set_property bit_width 8 $c
set_property access read-only $c
set c [ipx::add_field W $r]
set_property bit_offset 8 $c
set_property bit_width 8 $c
set_property access read-only $c
set c [ipx::add_field ACC $r]
set_property bit_offset 16 $c
set_property bit_width 8 $c
set_property access read-only $c
set r [ipx::add_register CTRL $ab]
set_property address_offset 0x08 $r
set_property size 32 $r
set c [ipx::add_field IRQ_EN $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set r [ipx::add_register ESTADO $ab]
set_property address_offset 0x0C $r
set_property size 32 $r
set c [ipx::add_field C $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set c [ipx::add_field DESB $r]
set_property bit_offset 1 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set r [ipx::add_register OCUPACION $ab]
set_property address_offset 0x10 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 3 $c
set_property access read-only $c
# el bloque reg0 que infiere el empaquetador sobra: el mapa es «registros»
foreach b [ipx::get_address_blocks -of_objects $mm] {
    if {[get_property NAME $b] ne "registros"} { ipx::remove_address_block [get_property NAME $b] $mm }
}
ipx::create_xgui_files $nucleo
ipx::update_checksums $nucleo
ipx::check_integrity $nucleo
ipx::save_core $nucleo
puts "IP en $ip_dir: [get_property vlnv $nucleo]"
