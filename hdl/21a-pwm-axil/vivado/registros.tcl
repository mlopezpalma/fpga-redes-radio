# GENERADO por genera.py desde registros.yaml: no editar a mano.
# Se ejecuta dentro de vivado/empaqueta.tcl, con el núcleo abierto.
# No se ha ejecutado aquí: comprobar en Vivado.
set nucleo [ipx::current_core]
set mm [ipx::add_memory_map s_axi $nucleo]
set_property slave_memory_map_ref s_axi \
    [ipx::get_bus_interfaces s_axi -of_objects $nucleo]
set ab [ipx::add_address_block registros $mm]
set_property range 64 $ab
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
set c [ipx::add_field EN $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set c [ipx::add_field IRQ_EN $r]
set_property bit_offset 1 $c
set_property bit_width 1 $c
set_property access read-write $c
set c [ipx::add_field PRESC $r]
set_property bit_offset 8 $c
set_property bit_width 8 $c
set_property access read-write $c
set r [ipx::add_register ESTADO $ab]
set_property address_offset 0x08 $r
set_property size 32 $r
set c [ipx::add_field FIN $r]
set_property bit_offset 0 $c
set_property bit_width 1 $c
set_property access read-write $c
set_property modified_write_value oneToClear $c
set r [ipx::add_register PERIODO $ab]
set_property address_offset 0x0C $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-write $c
set r [ipx::add_register CUENTA $ab]
set_property address_offset 0x10 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-only $c
set r [ipx::add_register CMP0 $ab]
set_property address_offset 0x14 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-write $c
set r [ipx::add_register CMP1 $ab]
set_property address_offset 0x18 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-write $c
set r [ipx::add_register CMP2 $ab]
set_property address_offset 0x1C $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-write $c
set r [ipx::add_register CMP3 $ab]
set_property address_offset 0x20 $r
set_property size 32 $r
set c [ipx::add_field VALOR $r]
set_property bit_offset 0 $c
set_property bit_width 16 $c
set_property access read-write $c
