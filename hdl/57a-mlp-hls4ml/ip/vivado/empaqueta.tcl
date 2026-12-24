# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 57a-mlp-hls4ml: empaqueta mlp_hls4ml_axi como IP de Vivado (component.xml).
#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>
# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.
set_param general.maxThreads 4
set aqui [file normalize [file join [file dirname [info script]] ..]]
set ip_dir [file normalize [lindex $argv 0]]
create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c
add_files -norecurse [list [file join $aqui rtl/mlp_hls4ml_ip.v] [file join $aqui rtl/mlp_hls4ml_axi.v] [file join $aqui rtl/mlp_hls4ml_fifo.v] [file join $aqui ../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s.v] [file join $aqui ../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_20_11_5_3_0_config2_s_w2_72_ROM_bkb.v] [file join $aqui ../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s.v] [file join $aqui ../rtl/hls/myproject_dense_resource_rf_leq_nin_ap_ufixed_ap_fixed_21_12_5_3_0_config4_s_w4_71_ROM_cud.v] [file join $aqui ../rtl/hls/myproject_fifo_w20_d2_S.v] [file join $aqui ../rtl/hls/myproject_fifo_w8_d2_S.v] [file join $aqui ../rtl/hls/myproject_mac_muladd_6ns_5ns_13s_14_1_1.v] [file join $aqui ../rtl/hls/myproject_mac_muladd_8ns_6s_16s_17_1_1.v] [file join $aqui ../rtl/hls/myproject_mac_muladd_8s_5ns_13s_14_1_1.v] [file join $aqui ../rtl/hls/myproject_mac_muladd_8s_8ns_16s_17_1_1.v] [file join $aqui ../rtl/hls/myproject_mul_8s_5ns_13_1_1.v] [file join $aqui ../rtl/hls/myproject_mul_8s_8ns_16_1_1.v] [file join $aqui ../rtl/hls/myproject_partselect_5ns_320ns_64ns_5_1_1.v] [file join $aqui ../rtl/hls/myproject_relu_ap_fixed_20_11_5_3_0_ap_ufixed_8_4_5_0_0_relu_config3_s.v] [file join $aqui ../rtl/hls/myproject_sparsemux_17_3_8_1_1.v] [file join $aqui ../rtl/hls/myproject.v] [file join $aqui ../rtl/mlp_hls4ml.v]]
add_files -norecurse [list [file join $aqui ../rtl/rom0.hex] [file join $aqui ../rtl/rom1.hex]]
set_property file_type {Memory File} [get_files [list rom0.hex rom1.hex]]
set_property top mlp_hls4ml_axi [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip_dir -vendor libro-fpga -library libro -taxonomy /UserIP -import_files -set_current true
set nucleo [ipx::current_core]
set_property name mlp_hls4ml_axi $nucleo
set_property version 1.0 $nucleo
set_property display_name {Red densa 64-16-10 de hls4ml (libro, 57a)} $nucleo
set_property description {Red densa 64-16-10 generada por hls4ml y Vitis HLS; imagen y logits por AXI4-Stream} $nucleo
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
set c [ipx::add_field BZ $r]
set_property bit_offset 0 $c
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
set c [ipx::add_field RES $r]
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
