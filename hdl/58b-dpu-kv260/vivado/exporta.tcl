# Abre el proyecto de 58b ya construido y exporta su diseño de bloques en JSON.
#   vivado -mode batch -source exporta.tcl -tclargs <salida de construir.py> <json>
set_param general.maxThreads 4
set sal [file normalize [lindex $argv 0]]
set aqui [file normalize [file dirname [info script]]]
open_project $sal/proyecto/kv260_dpu.xpr
open_bd_design [get_files kv260_dpu.bd]
source [file join $aqui .. .. .. herramientas bd_exporta.tcl]
bd_exporta [file normalize [lindex $argv 1]] 58b "DPU B4096 en la KV260"
