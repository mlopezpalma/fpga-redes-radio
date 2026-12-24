# 58b: la DPU (DPUCZDX8G 4.1) como IP en un diseño de bloques de la KV260.
#   vivado -mode batch -source kv260_dpu_bd.tcl -tclargs <IP de la DPU> <salida> [bd]
# <IP de la DPU>: la carpeta DPUCZDX8G_v4_1_0 de la TRD de AMD (licencia de AMD:
# no va en este repositorio). Con «bd» se para tras validar el diseño.
# Bloques: PS con el preajuste de la placa, Clocking Wizard (300 y 600 MHz),
# tres Processor System Reset, la DPU B4096 con UltraRAM y cuatro SmartConnect:
# registros por HPM0_LPD; datos por HP0 y HP1; instrucciones por HPC0.
set_param general.maxThreads 2
set ipdir [file normalize [lindex $argv 0]]
set sal   [file normalize [lindex $argv 1]]
set solo_bd [expr {[lindex $argv 2] eq "bd"}]
create_project kv260_dpu $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ipdir [current_project]
update_ip_catalog
create_bd_design kv260_dpu

# 1) el procesador: HPM0_LPD para los registros; HP0, HP1 y HPC0 de 128 bits
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps
set_property -dict [list \
    CONFIG.PSU__USE__M_AXI_GP0 {0} CONFIG.PSU__USE__M_AXI_GP1 {0} \
    CONFIG.PSU__USE__M_AXI_GP2 {1} CONFIG.PSU__MAXIGP2__DATA_WIDTH {32} \
    CONFIG.PSU__USE__S_AXI_GP0 {1} CONFIG.PSU__SAXIGP0__DATA_WIDTH {128} \
    CONFIG.PSU__USE__S_AXI_GP2 {1} CONFIG.PSU__SAXIGP2__DATA_WIDTH {128} \
    CONFIG.PSU__USE__S_AXI_GP3 {1} CONFIG.PSU__SAXIGP3__DATA_WIDTH {128} \
    CONFIG.PSU__USE__IRQ0 {1} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps

# 2) los dos relojes de la DPU: 1x para datos y control, 2x para los DSP;
#    con el mismo enrutado (MATCHED_ROUTING), porque son síncronos entre sí
set ck [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz relojes]
set_property -dict [list CONFIG.PRIM_SOURCE {Global_buffer} \
    CONFIG.CLK_OUT1_PORT {clk_dpu} CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {300} \
    CONFIG.CLKOUT2_USED {true} CONFIG.CLK_OUT2_PORT {clk_dsp} \
    CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {600} \
    CONFIG.CLKOUT1_MATCHED_ROUTING {true} CONFIG.CLKOUT2_MATCHED_ROUTING {true} \
    CONFIG.USE_LOCKED {true} CONFIG.USE_RESET {true} \
    CONFIG.RESET_TYPE {ACTIVE_LOW}] $ck
connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_pins relojes/clk_in1]
connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins relojes/resetn]

# 3) un reset síncrono por dominio: registros (100 MHz), DPU (300) y DSP (600)
foreach {nombre reloj} {rst_reg ps/pl_clk0 rst_dpu relojes/clk_dpu \
                        rst_dsp relojes/clk_dsp} {
  create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset $nombre
  connect_bd_net [get_bd_pins $reloj] [get_bd_pins $nombre/slowest_sync_clk]
  connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins $nombre/ext_reset_in]
}
connect_bd_net [get_bd_pins relojes/locked] [get_bd_pins rst_dpu/dcm_locked] \
    [get_bd_pins rst_dsp/dcm_locked]

# 4) la DPU: los parámetros de dpu_conf.vh de la TRD para la KV260
#    (sin SAVE_ARGMAX, como dpu_conf.vh: si no, la huella de arch.json cambia)
set dpu [create_bd_cell -type ip -vlnv xilinx.com:ip:dpuczdx8g:4.1 dpu]
set_property -dict [list CONFIG.VER_DPU_NUM {1} CONFIG.ARCH {4096} \
    CONFIG.ARCH_IMG_BKGRP {2} CONFIG.LOAD_AUGM {1} CONFIG.CONV_RELU_ADDON {3} \
    CONFIG.ALU_PARALLEL_USER {4} CONFIG.ALU_LEAKYRELU {0} CONFIG.SFM_ENA {0} \
    CONFIG.S_AXI_CLK_INDEPENDENT {1} CONFIG.CLK_GATING_ENA {0} \
    CONFIG.CONV_DSP_CASC_MAX {4} CONFIG.CONV_DSP_ACCU_ENA {1} \
    CONFIG.URAM_N_USER {48} CONFIG.TIMESTAMP_ENA {1} CONFIG.SAVE_ARGMAX_ENA {0}] $dpu
puts "DPU [get_property CONFIG.DNNDK_PRINT $dpu]"
connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_pins dpu/s_axi_aclk]
connect_bd_net [get_bd_pins rst_reg/peripheral_aresetn] \
    [get_bd_pins dpu/s_axi_aresetn]
connect_bd_net [get_bd_pins relojes/clk_dpu] [get_bd_pins dpu/m_axi_dpu_aclk]
connect_bd_net [get_bd_pins rst_dpu/peripheral_aresetn] \
    [get_bd_pins dpu/m_axi_dpu_aresetn]
connect_bd_net [get_bd_pins relojes/clk_dsp] [get_bd_pins dpu/dpu_2x_clk]
connect_bd_net [get_bd_pins rst_dsp/peripheral_aresetn] \
    [get_bd_pins dpu/dpu_2x_resetn]
connect_bd_net [get_bd_pins dpu/dpu0_interrupt] [get_bd_pins ps/pl_ps_irq0]

# 5) las interconexiones: una SmartConnect por camino (maestro -> esclavo)
proc camino {nombre maestro esclavo reloj rst} {
  set c [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect $nombre]
  set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $c
  connect_bd_intf_net [get_bd_intf_pins $maestro] [get_bd_intf_pins $nombre/S00_AXI]
  connect_bd_intf_net [get_bd_intf_pins $nombre/M00_AXI] [get_bd_intf_pins $esclavo]
  connect_bd_net [get_bd_pins $reloj] [get_bd_pins $nombre/aclk]
  connect_bd_net [get_bd_pins $rst] [get_bd_pins $nombre/aresetn]
}
camino smc_reg  ps/M_AXI_HPM0_LPD    dpu/S_AXI          ps/pl_clk0 \
    rst_reg/interconnect_aresetn
camino smc_hp0  dpu/DPU0_M_AXI_DATA0 ps/S_AXI_HP0_FPD   relojes/clk_dpu \
    rst_dpu/interconnect_aresetn
camino smc_hp1  dpu/DPU0_M_AXI_DATA1 ps/S_AXI_HP1_FPD   relojes/clk_dpu \
    rst_dpu/interconnect_aresetn
camino smc_hpc0 dpu/DPU0_M_AXI_INSTR ps/S_AXI_HPC0_FPD  relojes/clk_dpu \
    rst_dpu/interconnect_aresetn
connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_pins ps/maxihpm0_lpd_aclk]
connect_bd_net [get_bd_pins relojes/clk_dpu] [get_bd_pins ps/saxihp0_fpd_aclk] \
    [get_bd_pins ps/saxihp1_fpd_aclk] [get_bd_pins ps/saxihpc0_fpd_aclk]

# 6) direcciones: los registros donde los pone la TRD (16 MiB en 0x8F00_0000);
#    los tres maestros de la DPU ven la DDR entera
assign_bd_address -offset 0x8F000000 -range 16M -force \
    -target_address_space [get_bd_addr_spaces ps/Data] \
    [get_bd_addr_segs dpu/S_AXI/reg0]
assign_bd_address
validate_bd_design
save_bd_design
foreach c [get_bd_cells] {
  puts "CELDA [get_property NAME $c] [get_property VLNV $c]"
}
foreach e [get_bd_addr_spaces] {
  foreach s [get_bd_addr_segs -of_objects $e] {
    puts "DIRECCION $e [get_property NAME $s] [get_property OFFSET $s]\
 [get_property RANGE $s]"
  }
}
report_ip_status -file $sal/ip_estado.txt
set bd [get_files kv260_dpu.bd]
set gen $sal/proyecto/kv260_dpu.gen/sources_1/bd/kv260_dpu
if {$solo_bd} {
  # generar la IP (sin sintetizar) basta para el arch.json con la huella
  generate_target all $bd
  foreach a [glob -nocomplain $gen/ip/*dpu*/arch.json] { file copy -force $a $sal/arch.json }
  return
}

# 7) envoltorio, síntesis fuera de contexto por IP, implementación y bitstream;
#    cada proceso hijo de Vivado empieza con el mismo tope de hilos, y van de
#    uno en uno y con dos hilos: con cuatro procesos de síntesis a la vez, 8 y 14 GB
#    no bastaron (2026-12-24)
make_wrapper -files $bd -top
add_files -norecurse $gen/hdl/kv260_dpu_wrapper.v
set_property top kv260_dpu_wrapper [current_fileset]
generate_target all $bd
create_ip_run $bd
set hilos $sal/hilos.tcl
set f [open $hilos w]; puts $f "set_param general.maxThreads 2"; close $f
foreach r [get_runs -filter {IS_SYNTHESIS}] {
  set_property STEPS.SYNTH_DESIGN.TCL.PRE $hilos $r
}
# la estrategia de implementación de la TRD (prj_config: Performance_Explore);
# con la de por defecto la DPU no cierra a 300/600 MHz (2026-12-24)
set_property strategy Performance_Explore [get_runs impl_1]
set_property STEPS.OPT_DESIGN.TCL.PRE $hilos [get_runs impl_1]
launch_runs impl_1 -to_step write_bitstream -jobs 1
wait_on_run impl_1
open_run impl_1
report_utilization -file $sal/util.txt
report_utilization -hierarchical -hierarchical_depth 2 -file $sal/util_jerarquia.txt
report_timing_summary -file $sal/tiempos.txt
file copy -force [glob $sal/proyecto/kv260_dpu.runs/impl_1/*.bit] $sal/kv260_dpu.bit
file copy -force [glob $gen/hw_handoff/kv260_dpu.hwh] $sal/kv260_dpu.hwh
foreach a [glob -nocomplain $gen/ip/*dpu*/arch.json] {
  file copy -force $a $sal/arch.json
}
write_hw_platform -fixed -include_bit -force $sal/kv260_dpu.xsa
