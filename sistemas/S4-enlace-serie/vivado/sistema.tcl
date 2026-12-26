# GENERADO por herramientas/sistema.py desde sistema.yaml: no editar a mano.
# S4-enlace-serie: Enlace serie 8b/10b con alineación de comas. Diseño de bloques de la KV260 hasta el bitstream y el XSA.
set_param general.maxThreads 4
set sal {<salida>}
source {<repo>/herramientas/bd_exporta.tcl}
set f [open $sal/resultado.tsv w]
proc apunta {k v} { global f; puts $f "$k\t$v"; flush $f }
set t0 [clock milliseconds]
create_project s4_enlace $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths [list {<repo>/.construccion/ip/36a-8b10b/repo} {<repo>/.construccion/ip/36b-alineador/repo}] [current_project]
update_ip_catalog
add_files -norecurse {<salida>/adaptadores/s4_enlace_ent.v}
add_files -norecurse {<salida>/adaptadores/enlace.v}
add_files -norecurse {<salida>/adaptadores/s4_enlace_paq.v}
update_compile_order -fileset sources_1
create_bd_design s4_enlace
proc une {de args} { foreach a $args { connect_bd_net [get_bd_pins $de] [get_bd_pins $a] } }
proc bus {de a} { connect_bd_intf_net [get_bd_intf_pins $de] [get_bd_intf_pins $a] }
# el procesador con el preajuste de la KV260: M_AXI_HPM0_FPD para los registros, pl_clk0 a 100 MHz
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps
set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__USE__IRQ0 {1} \
    CONFIG.PSU__USE__S_AXI_GP2 {1} CONFIG.PSU__SAXIGP2__DATA_WIDTH {128} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_pl
une ps/pl_clk0 rst_pl/slowest_sync_clk ps/maxihpm0_fpd_aclk
une ps/pl_resetn0 rst_pl/ext_reset_in
# los registros de todas las IP (y del DMA) en un SmartConnect
set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc]
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {3}] $smc
bus ps/M_AXI_HPM0_FPD smc/S00_AXI
une ps/pl_clk0 smc/aclk
une rst_pl/interconnect_aresetn smc/aresetn
# las IP del libro
create_bd_cell -type ip -vlnv libro-fpga:libro:c8b10b_axi:1.0 c8b
une ps/pl_clk0 c8b/aclk
une rst_pl/peripheral_aresetn c8b/aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:alineador_axi:1.0 ali
une ps/pl_clk0 ali/aclk
une rst_pl/peripheral_aresetn ali/aresetn
# los adaptadores
create_bd_cell -type module -reference s4_enlace_ent ent
une ps/pl_clk0 ent/aclk
une rst_pl/peripheral_aresetn ent/aresetn
create_bd_cell -type module -reference enlace enl
set_property -dict [list CONFIG.DESFASE {3}] [get_bd_cells enl]
une ps/pl_clk0 enl/aclk
une rst_pl/peripheral_aresetn enl/aresetn
create_bd_cell -type module -reference s4_enlace_paq paq
une ps/pl_clk0 paq/aclk
une rst_pl/peripheral_aresetn paq/aresetn
# los flujos entre IP
bus ent/m_axis c8b/s_axis_cod_ent
bus c8b/m_axis_cod enl/s_axis
bus enl/m_axis_al ali/s_axis_x
bus enl/m_axis c8b/s_axis_dec_ent
bus c8b/m_axis_dec paq/s_axis
une ali/sal enl/sal
une ali/coma enl/coma
# el AXI DMA (PG021), sin scatter-gather, y su camino a la DDR por S_AXI_HP0_FPD
set d [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma]
set_property -dict [list CONFIG.c_include_sg {0} CONFIG.c_sg_length_width {23} \
    CONFIG.c_include_mm2s {1} CONFIG.c_include_s2mm {1} \
    CONFIG.c_m_axis_mm2s_tdata_width {16} CONFIG.c_m_axi_mm2s_data_width {64} CONFIG.c_mm2s_burst_size {16} \
    CONFIG.c_s_axis_s2mm_tdata_width {16} CONFIG.c_m_axi_s2mm_data_width {64} CONFIG.c_s2mm_burst_size {16} \
] $d
set h [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc_hp]
set_property -dict [list CONFIG.NUM_SI {2} CONFIG.NUM_MI {1}] $h
bus smc_hp/M00_AXI ps/S_AXI_HP0_FPD
une ps/pl_clk0 dma/s_axi_lite_aclk smc_hp/aclk ps/saxihp0_fpd_aclk
une rst_pl/peripheral_aresetn dma/axi_resetn
une rst_pl/interconnect_aresetn smc_hp/aresetn
bus dma/M_AXI_MM2S smc_hp/S00_AXI
une ps/pl_clk0 dma/m_axi_mm2s_aclk
bus dma/M_AXIS_MM2S ent/s_axis
bus dma/M_AXI_S2MM smc_hp/S01_AXI
une ps/pl_clk0 dma/m_axi_s2mm_aclk
bus paq/m_axis dma/S_AXIS_S2MM
# el bus de registros: un esclavo por salida del SmartConnect
bus smc/M00_AXI c8b/s_axi
bus smc/M01_AXI ali/s_axi
bus smc/M02_AXI dma/S_AXI_LITE
# las interrupciones, juntas, a pl_ps_irq0
set i [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq]
set_property CONFIG.NUM_PORTS {3} $i
une c8b/irq irq/In0
une dma/mm2s_introut irq/In1
une dma/s2mm_introut irq/In2
une irq/dout ps/pl_ps_irq0
# el mapa de direcciones: cada esclavo en su ventana de 64 KiB, en el orden de las celdas
assign_bd_address -offset 0xA0000000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs c8b/s_axi/*]
assign_bd_address -offset 0xA0010000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs ali/s_axi/*]
assign_bd_address -offset 0xA0020000 -range 64K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs dma/S_AXI_LITE/*]
assign_bd_address   ;# lo que queda: los maestros del DMA ven la DDR
set ok [expr {[catch {validate_bd_design} m] == 0}]
apunta validado $ok
if {!$ok} { apunta error_valida $m }
bd_exporta $sal/bd.json sistema {Enlace serie 8b/10b con alineación de comas}
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {
    apunta direccion "[get_property NAME $s]|[get_property OFFSET $s]|[get_property RANGE $s]"
}
foreach m [get_msg_config -count -severity {CRITICAL WARNING}] { apunta criticos $m }
save_bd_design
apunta s_bd [expr {([clock milliseconds] - $t0) / 1000.0}]
if {!$ok} { close $f; exit 1 }
# envoltorio, restricciones, síntesis, implementación (-jobs 1), bitstream y XSA
set bd [get_files s4_enlace.bd]
make_wrapper -files $bd -top
add_files -norecurse $sal/proyecto/s4_enlace.gen/sources_1/bd/s4_enlace/hdl/s4_enlace_wrapper.v
add_files -fileset constrs_1 -norecurse $sal/s4_enlace.xdc
set_property top s4_enlace_wrapper [current_fileset]
set_property STEPS.WRITE_BITSTREAM.TCL.PRE [file join $sal antes_bitstream.tcl] [get_runs impl_1]
set t1 [clock milliseconds]
launch_runs impl_1 -to_step write_bitstream -jobs 1
wait_on_run impl_1
apunta estado_impl [get_property STATUS [get_runs impl_1]]
apunta s_impl [expr {([clock milliseconds] - $t1) / 1000.0}]
open_run impl_1
report_utilization -file $sal/util.txt
report_utilization -hierarchical -file $sal/util_jerarquia.txt
report_timing_summary -file $sal/tiempos.txt
report_clocks -file $sal/relojes.txt
set bit [glob -nocomplain $sal/proyecto/s4_enlace.runs/impl_1/*.bit]
if {[llength $bit]} { file copy -force [lindex $bit 0] $sal/s4_enlace.bit }
if {[catch {write_hw_platform -fixed -include_bit -force $sal/s4_enlace.xsa} m]} { apunta error_xsa $m }
apunta fin 1
close $f
