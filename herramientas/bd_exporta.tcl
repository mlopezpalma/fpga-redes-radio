# bd_exporta.tcl: escribe en JSON el diseño de bloques abierto en Vivado, para
# dibujarlo con herramientas/bd_dibujo.py. Lo que sale es lo que hay en Vivado.
#
# Dos usos:
#   1) dentro de una sesión de Vivado, con el diseño de bloques abierto:
#        source herramientas/bd_exporta.tcl
#        bd_exporta salida.json ?paso? ?nota?
#   2) desde la terminal, construyendo un diseño con su propio Tcl y parando
#      antes de una orden (por defecto, make_wrapper):
#        vivado -mode batch -source herramientas/bd_exporta.tcl -tclargs \
#            --tcl hdl/13a-axi-lite/vivado/kv260_bd.tcl --json x.json \
#            [--hasta make_wrapper] -- <argumentos del Tcl del diseño>
#      El Tcl del diseño se ejecuta hasta la primera línea que empieza por la
#      orden de --hasta; después se valida (validate_bd_design) y se exporta.
#
# Formato (objeto JSON, todas las claves siempre presentes):
#   formato     "bd-libro-1"
#   diseno      nombre del diseño de bloques; vivado: versión; parte: la FPGA
#   paso, nota  lo que se pase a bd_exporta (o "" si nada)
#   validado    true si validate_bd_design no dio error en esta exportación
#   celdas      [{nombre, vlnv, tipo ("ip", "module_ref" o "hier"),
#                 parametros {CONFIG.X sin «CONFIG.»: valor} (en el PS, solo los
#                   PSU__USE__*, PSU__*DATA_WIDTH y PSU__*FREQMHZ activos),
#                 pines [{nombre, dir (I, O, IO), tipo (clk, rst, intr, data,
#                   undef…), ancho, freq_hz, polaridad}],
#                 interfaces [{nombre, modo (Master, Slave, MirroredMaster…),
#                   vlnv (tipo de bus), protocolo, ancho_datos, freq_hz}]}]
#   puertos     [{nombre, dir, tipo, ancho, freq_hz}]: puertos externos simples
#   puertos_intf [{nombre, modo, vlnv}]: puertos externos de interfaz
#   redes       [{nombre, extremos ["celda/pin" o "puerto"]}]: hilos
#   redes_intf  [{nombre, extremos ["celda/interfaz" o "puerto"]}]: interfaces
#   direcciones [{maestro "celda/espacio", esclavo "celda/interfaz/bloque" (puede
#                 quedar vacío: el segmento SEG_<celda>_<bloque> lo identifica),
#                 segmento (nombre del asignado, SEG_…), desplazamiento "0x…",
#                 rango "0x…" (bytes), excluido}]
# Los extremos de una red se reconocen por su dirección: el pin O (o la
# interfaz Master) es el que la gobierna.

proc _bdx_esc {s} {
    set s [string map [list "\\" "\\\\" "\"" "\\\"" "\n" "\\n" "\t" " "] $s]
    return "\"$s\""
}

proc _bdx_prop {obj nombre} {
    if {[catch {set v [get_property $nombre $obj]}]} { return "" }
    return $v
}

proc _bdx_lista {elems} { return "\[[join $elems ,]\]" }

proc _bdx_param_util {celda nombre valor} {
    # en el PS hay más de mil parámetros: se guardan solo los que dicen qué
    # puertos usa el diseño, sus anchos y sus relojes
    set vlnv [get_property VLNV $celda]
    if {![string match "*zynq_ultra_ps_e*" $vlnv]} { return 1 }
    if {[string match "PSU__USE__*" $nombre] && $valor ne "0"} { return 1 }
    if {[string match "PSU__*DATA_WIDTH" $nombre]} { return 1 }
    if {[string match "PSU__CRL_APB__PL?_REF_CTRL__*FREQMHZ" $nombre]} { return 1 }
    if {[string match "PSU__FPGA_PL?_ENABLE" $nombre] && $valor ne "0"} { return 1 }
    return 0
}

proc _bdx_pin {p} {
    set iz [_bdx_prop $p LEFT]
    set de [_bdx_prop $p RIGHT]
    set ancho 1
    if {$iz ne "" && $de ne ""} { set ancho [expr {abs($iz - $de) + 1}] }
    set f [_bdx_prop $p CONFIG.FREQ_HZ]
    set pol [_bdx_prop $p CONFIG.POLARITY]
    return "{\"nombre\":[_bdx_esc [get_property NAME $p]],\
\"dir\":[_bdx_esc [_bdx_prop $p DIR]],\"tipo\":[_bdx_esc [_bdx_prop $p TYPE]],\
\"ancho\":$ancho,\"freq_hz\":[_bdx_esc $f],\"polaridad\":[_bdx_esc $pol]}"
}

proc _bdx_intf {i} {
    return "{\"nombre\":[_bdx_esc [get_property NAME $i]],\
\"modo\":[_bdx_esc [_bdx_prop $i MODE]],\"vlnv\":[_bdx_esc [_bdx_prop $i VLNV]],\
\"protocolo\":[_bdx_esc [_bdx_prop $i CONFIG.PROTOCOL]],\
\"ancho_datos\":[_bdx_esc [_bdx_prop $i CONFIG.DATA_WIDTH]],\
\"freq_hz\":[_bdx_esc [_bdx_prop $i CONFIG.FREQ_HZ]]}"
}

# nombre corto de un pin o interfaz de celda: «celda/pin»; de un puerto: «pin»
proc _bdx_extremo {obj} {
    return [string trimleft [get_property PATH $obj] /]
}

proc bd_exporta {fichero {paso ""} {nota ""}} {
    set validado [expr {![catch {validate_bd_design}]}]
    set celdas {}
    foreach c [lsort [get_bd_cells]] {
        set pars {}
        foreach k [lsort [list_property $c CONFIG.*]] {
            set n [string range $k 7 end]
            if {[string match "*.VALUE_SRC" $n]} { continue }
            set v [get_property $k $c]
            if {![_bdx_param_util $c $n $v]} { continue }
            lappend pars "[_bdx_esc $n]:[_bdx_esc $v]"
        }
        set pines {}
        foreach p [lsort [get_bd_pins -quiet -of_objects $c]] {
            # los pines que forman parte de una interfaz van con su interfaz
            if {[llength [get_bd_intf_pins -quiet -of_objects $p]]} { continue }
            lappend pines [_bdx_pin $p]
        }
        set intfs {}
        foreach i [lsort [get_bd_intf_pins -quiet -of_objects $c]] {
            lappend intfs [_bdx_intf $i]
        }
        lappend celdas "{\"nombre\":[_bdx_esc [get_property NAME $c]],\
\"vlnv\":[_bdx_esc [_bdx_prop $c VLNV]],\"tipo\":[_bdx_esc [_bdx_prop $c TYPE]],\
\"parametros\":{[join $pars ,]},\"pines\":[_bdx_lista $pines],\
\"interfaces\":[_bdx_lista $intfs]}"
    }
    set puertos {}
    foreach p [lsort [get_bd_ports -quiet]] {
        if {[llength [get_bd_intf_ports -quiet -of_objects $p]]} { continue }
        lappend puertos [_bdx_pin $p]
    }
    set pintf {}
    foreach p [lsort [get_bd_intf_ports -quiet]] { lappend pintf [_bdx_intf $p] }
    set redes {}
    foreach n [lsort [get_bd_nets -quiet]] {
        set ex {}
        foreach p [get_bd_pins -quiet -of_objects $n] {
            lappend ex [_bdx_esc [_bdx_extremo $p]]
        }
        foreach p [get_bd_ports -quiet -of_objects $n] {
            lappend ex [_bdx_esc [_bdx_extremo $p]]
        }
        lappend redes "{\"nombre\":[_bdx_esc [get_property NAME $n]],\
\"extremos\":[_bdx_lista [lsort -unique $ex]]}"
    }
    set rintf {}
    foreach n [lsort [get_bd_intf_nets -quiet]] {
        set ex {}
        foreach p [get_bd_intf_pins -quiet -of_objects $n] {
            lappend ex [_bdx_esc [_bdx_extremo $p]]
        }
        foreach p [get_bd_intf_ports -quiet -of_objects $n] {
            lappend ex [_bdx_esc [_bdx_extremo $p]]
        }
        lappend rintf "{\"nombre\":[_bdx_esc [get_property NAME $n]],\
\"extremos\":[_bdx_lista [lsort -unique $ex]]}"
    }
    # los segmentos de un esclavo (celda/interfaz/bloque) llevan a los segmentos
    # asignados en el espacio de cada maestro (celda/espacio/SEG_…)
    array set _esclavo_de {}
    foreach s [get_bd_addr_segs -quiet] {
        if {[string match "SEG_*" [get_property NAME $s]]} { continue }
        foreach a [get_bd_addr_segs -quiet -of_objects $s] {
            set _esclavo_de([get_property PATH $a]) [string trimleft [get_property PATH $s] /]
        }
    }
    set dirs {}
    foreach esp [lsort [get_bd_addr_spaces -quiet]] {
        foreach s [lsort [get_bd_addr_segs -quiet -of_objects $esp]] {
            if {![string match "SEG_*" [get_property NAME $s]]} { continue }
            set nombre_esc ""
            if {[info exists _esclavo_de([get_property PATH $s])]} {
                set nombre_esc $_esclavo_de([get_property PATH $s])
            }
            set exc [_bdx_prop $s EXCLUDED]
            if {$exc eq ""} { set exc 0 }
            lappend dirs "{\"maestro\":[_bdx_esc [string trimleft [get_property PATH $esp] /]],\
\"esclavo\":[_bdx_esc $nombre_esc],\"segmento\":[_bdx_esc [get_property NAME $s]],\
\"desplazamiento\":[_bdx_esc [_bdx_prop $s OFFSET]],\"rango\":[_bdx_esc [_bdx_prop $s RANGE]],\
\"excluido\":[expr {$exc ? "true" : "false"}]}"
        }
    }
    set bd [current_bd_design]
    set f [open $fichero w]
    fconfigure $f -encoding utf-8
    puts $f "{\"formato\":\"bd-libro-1\",\"diseno\":[_bdx_esc [get_property NAME $bd]],\
\"vivado\":[_bdx_esc [version -short]],\"parte\":[_bdx_esc [get_property PART [current_project]]],\
\"paso\":[_bdx_esc $paso],\"nota\":[_bdx_esc $nota],\
\"validado\":[expr {$validado ? "true" : "false"}],\n\"celdas\":[_bdx_lista $celdas],\
\n\"puertos\":[_bdx_lista $puertos],\n\"puertos_intf\":[_bdx_lista $pintf],\
\n\"redes\":[_bdx_lista $redes],\n\"redes_intf\":[_bdx_lista $rintf],\
\n\"direcciones\":[_bdx_lista $dirs]}"
    close $f
    puts "BD_EXPORTA $fichero celdas=[llength $celdas] redes=[llength $redes]\
 redes_intf=[llength $rintf] direcciones=[llength $dirs] validado=$validado"
    return $validado
}

# uso 2: construir con el Tcl de un diseño, parar antes de --hasta y exportar
if {[info exists argv] && [lsearch -exact $argv --tcl] >= 0} {
    set_param general.maxThreads 4
    set _i [lsearch -exact $argv --tcl]
    set _tcl [file normalize [lindex $argv [expr {$_i + 1}]]]
    set _json [file normalize [lindex $argv [expr {[lsearch -exact $argv --json] + 1}]]]
    set _hasta make_wrapper
    if {[lsearch -exact $argv --hasta] >= 0} {
        set _hasta [lindex $argv [expr {[lsearch -exact $argv --hasta] + 1}]]
    }
    set _sep [lsearch -exact $argv --]
    set argv [expr {$_sep >= 0 ? [lrange $argv [expr {$_sep + 1}] end] : {}}]
    set argc [llength $argv]
    set _f [open $_tcl]
    set _texto [read $_f]
    close $_f
    set _corte [regexp -indices -line -- "^\\s*$_hasta\\M" $_texto _pos]
    if {$_corte} { set _texto [string range $_texto 0 [expr {[lindex $_pos 0] - 1}]] }
    info script $_tcl
    uplevel #0 $_texto
    bd_exporta $_json
}
