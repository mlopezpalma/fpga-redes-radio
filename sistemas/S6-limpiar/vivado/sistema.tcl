# GENERADO por herramientas/sistema.py desde sistema.yaml: no editar a mano.
# S6-limpiar: Ecualizar, suavizar, abrir y medir. Diseño de bloques de la KV260 hasta el bitstream y el XSA.
set_param general.maxThreads 4
set sal {<salida>}
source {<repo>/herramientas/bd_exporta.tcl}
set f [open $sal/resultado.tsv w]
proc apunta {k v} { global f; puts $f "$k\t$v"; flush $f }
set t0 [clock milliseconds]
create_project s6_limpiar $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths [list {<repo>/.construccion/ip/33c-captura-dvp/repo} {<repo>/.construccion/ip/33g-ecualizacion/repo} {<repo>/.construccion/ip/33e-convolucion/repo} {<repo>/.construccion/ip/33f-morfologia/repo} {<repo>/.construccion/ip/33f-morfologia/repo} {<repo>/.construccion/ip/33d-centroide/repo}] [current_project]
update_ip_catalog
add_files -norecurse {<salida>/adaptadores/s6_limpiar_paq.v}
update_compile_order -fileset sources_1
create_bd_design s6_limpiar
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
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {7}] $smc
bus ps/M_AXI_HPM0_FPD smc/S00_AXI
une ps/pl_clk0 smc/aclk
une rst_pl/interconnect_aresetn smc/aresetn
# el reloj pclk entra por una patilla, con su reset sincronizado
create_bd_port -dir I -type clk -freq_hz 24000000 pclk
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_pclk
connect_bd_net [get_bd_ports pclk] [get_bd_pins rst_pclk/slowest_sync_clk]
une ps/pl_resetn0 rst_pclk/ext_reset_in
# las IP del libro
create_bd_cell -type ip -vlnv libro-fpga:libro:captura_dvp_axi:1.0 cam
une ps/pl_clk0 cam/aclk
une rst_pl/peripheral_aresetn cam/aresetn
connect_bd_net [get_bd_ports pclk] [get_bd_pins cam/pclk]
une rst_pclk/peripheral_aresetn cam/pclk_aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:ecualizacion_axi:1.0 ecu
une ps/pl_clk0 ecu/aclk
une rst_pl/peripheral_aresetn ecu/aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:convolucion_axi:1.0 gau
une ps/pl_clk0 gau/aclk
une rst_pl/peripheral_aresetn gau/aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 ero
une ps/pl_clk0 ero/aclk
une rst_pl/peripheral_aresetn ero/aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 dil
une ps/pl_clk0 dil/aclk
une rst_pl/peripheral_aresetn dil/aresetn
create_bd_cell -type ip -vlnv libro-fpga:libro:centroide_axi:1.0 cen
une ps/pl_clk0 cen/aclk
une rst_pl/peripheral_aresetn cen/aresetn
# los adaptadores
set c [create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo cdc]
set_property -dict [list CONFIG.IS_ACLK_ASYNC {1} CONFIG.FIFO_DEPTH {16} CONFIG.TDATA_NUM_BYTES {1} CONFIG.TUSER_WIDTH {1}] $c
connect_bd_net [get_bd_ports pclk] [get_bd_pins cdc/s_axis_aclk]
une rst_pclk/peripheral_aresetn cdc/s_axis_aresetn
une ps/pl_clk0 cdc/m_axis_aclk
create_bd_cell -type module -reference s6_limpiar_paq paq
une ps/pl_clk0 paq/aclk
une rst_pl/peripheral_aresetn paq/aresetn
# los flujos entre IP
bus cam/m_axis_y cdc/S_AXIS
bus cdc/M_AXIS ecu/s_axis_x
bus ecu/m_axis_y gau/s_axis_x
bus gau/m_axis_y ero/s_axis_x
bus ero/m_axis_y dil/s_axis_x
bus dil/m_axis_y cen/s_axis_x
bus cen/m_axis_res paq/s_axis
# el AXI DMA (PG021), sin scatter-gather, y su camino a la DDR por S_AXI_HP0_FPD
set d [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma]
set_property -dict [list CONFIG.c_include_sg {0} CONFIG.c_sg_length_width {23} \
    CONFIG.c_include_mm2s {0} CONFIG.c_include_s2mm {1} \
    CONFIG.c_s_axis_s2mm_tdata_width {128} CONFIG.c_m_axi_s2mm_data_width {128} CONFIG.c_s2mm_burst_size {16} \
] $d
set h [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc_hp]
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $h
bus smc_hp/M00_AXI ps/S_AXI_HP0_FPD
une ps/pl_clk0 dma/s_axi_lite_aclk smc_hp/aclk ps/saxihp0_fpd_aclk
une rst_pl/peripheral_aresetn dma/axi_resetn
une rst_pl/interconnect_aresetn smc_hp/aresetn
bus dma/M_AXI_S2MM smc_hp/S00_AXI
une ps/pl_clk0 dma/m_axi_s2mm_aclk
bus paq/m_axis dma/S_AXIS_S2MM
# el bus de registros: un esclavo por salida del SmartConnect
bus smc/M00_AXI cam/s_axi
bus smc/M01_AXI ecu/s_axi
bus smc/M02_AXI gau/s_axi
bus smc/M03_AXI ero/s_axi
bus smc/M04_AXI dil/s_axi
bus smc/M05_AXI cen/s_axi
bus smc/M06_AXI dma/S_AXI_LITE
# los conduits que salen a las patillas
create_bd_port -dir I cam_vsync
connect_bd_net [get_bd_ports cam_vsync] [get_bd_pins cam/vsync]
create_bd_port -dir I cam_href
connect_bd_net [get_bd_ports cam_href] [get_bd_pins cam/href]
create_bd_port -dir I -from 7 -to 0 cam_d
connect_bd_net [get_bd_ports cam_d] [get_bd_pins cam/d]
# las interrupciones, juntas, a pl_ps_irq0
set i [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq]
set_property CONFIG.NUM_PORTS {3} $i
une ecu/irq irq/In0
une cen/irq irq/In1
une dma/s2mm_introut irq/In2
une irq/dout ps/pl_ps_irq0
# el mapa de direcciones: cada esclavo en su ventana de 64 KiB, en el orden de las celdas
assign_bd_address -offset 0xA0000000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs cam/s_axi/*]
assign_bd_address -offset 0xA0010000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs ecu/s_axi/*]
assign_bd_address -offset 0xA0020000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs gau/s_axi/*]
assign_bd_address -offset 0xA0030000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs ero/s_axi/*]
assign_bd_address -offset 0xA0040000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs dil/s_axi/*]
assign_bd_address -offset 0xA0050000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs cen/s_axi/*]
assign_bd_address -offset 0xA0060000 -range 64K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs dma/S_AXI_LITE/*]
assign_bd_address   ;# lo que queda: los maestros del DMA ven la DDR
set ok [expr {[catch {validate_bd_design} m] == 0}]
apunta validado $ok
if {!$ok} { apunta error_valida $m }
bd_exporta $sal/bd.json sistema {Ecualizar, suavizar, abrir y medir}
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {
    apunta direccion "[get_property NAME $s]|[get_property OFFSET $s]|[get_property RANGE $s]"
}
foreach m [get_msg_config -count -severity {CRITICAL WARNING}] { apunta criticos $m }
save_bd_design
apunta s_bd [expr {([clock milliseconds] - $t0) / 1000.0}]
if {!$ok} { close $f; exit 1 }
# envoltorio, restricciones, síntesis, implementación (-jobs 1), bitstream y XSA
set bd [get_files s6_limpiar.bd]
make_wrapper -files $bd -top
add_files -norecurse $sal/proyecto/s6_limpiar.gen/sources_1/bd/s6_limpiar/hdl/s6_limpiar_wrapper.v
add_files -fileset constrs_1 -norecurse $sal/s6_limpiar.xdc
set_property top s6_limpiar_wrapper [current_fileset]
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
set bit [glob -nocomplain $sal/proyecto/s6_limpiar.runs/impl_1/*.bit]
if {[llength $bit]} { file copy -force [lindex $bit 0] $sal/s6_limpiar.bit }
if {[catch {write_hw_platform -fixed -include_bit -force $sal/s6_limpiar.xsa} m]} { apunta error_xsa $m }
apunta fin 1
close $f
