# 22a: empaqueta el IP propio y construye el producto en una sola sesión.
#   vivado -mode batch -source construir.tcl -tclargs <salida> <N>
set aqui [file normalize [file dirname [info script]]]
set sal  [file normalize [lindex $argv 0]]
set n    [lindex $argv 1]
set argv [list $sal/ip]
source [file join $aqui empaqueta.tcl]
set argv [list $sal/ip $sal $n]
source [file join $aqui producto.tcl]
