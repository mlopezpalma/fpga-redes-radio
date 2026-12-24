# 41b-estereo-axis en la Kria KR260: diseño de bloques en Tcl hasta el bitstream.
#   vivado -mode batch -source kr260_bd.tcl -tclargs <carpeta de salida>
# PS con el preajuste de la placa, un AXI DMA que lee el par estéreo de la
# DDR y escribe la disparidad, y el acelerador como «module reference».
set aqui [file normalize [file dirname [info script]]]
set sal  [file normalize [lindex $argv 0]]
set hdl  [file normalize [file join $aqui .. ..]]
create_project kr260_estereo $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kr260_som:part0:1.1 [current_project]
add_files [list $hdl/33a-sobel/rtl/ventana3x3.v \
    $hdl/41a-estereo-sad/rtl/estereo_sad.v $hdl/41b-estereo-axis/rtl/estereo_axis.v]
create_bd_design kr260

# 1) el procesador: HPM0 para registros, HP0 para que el DMA lea la DDR
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps
set_property -dict [list \
    CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__USE__S_AXI_GP2 {1} CONFIG.PSU__SAXIGP2__DATA_WIDTH {64} \
    CONFIG.PSU__USE__IRQ0 {1} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {200}] $ps

# 2) el DMA: sin scatter-gather, flujos de 16 bits, hasta 64 MiB por orden
set dma [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma]
set_property -dict [list CONFIG.c_include_sg {0} \
    CONFIG.c_sg_length_width {26} CONFIG.c_m_axis_mm2s_tdata_width {16} \
    CONFIG.c_s_axis_s2mm_tdata_width {16} \
    CONFIG.c_m_axi_mm2s_data_width {64} CONFIG.c_m_axi_s2mm_data_width {64} \
    CONFIG.c_mm2s_burst_size {64} CONFIG.c_s2mm_burst_size {64}] $dma

# 3) el acelerador para imágenes VGA, entre los dos flujos del DMA
create_bd_cell -type module -reference estereo_axis sad
set_property -dict [list CONFIG.ANCHO {640} CONFIG.ALTO {480}] [get_bd_cells sad]
connect_bd_intf_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_pins sad/s_axis]
connect_bd_intf_net [get_bd_intf_pins sad/m_axis] [get_bd_intf_pins dma/S_AXIS_S2MM]

# 4) conexiones automáticas: registros por HPM0, datos por HP0
set reloj {/ps/pl_clk0 (200 MHz)}
foreach esclavo {dma/S_AXI_LITE sad/s_axi} {
  apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config [list \
      Master {/ps/M_AXI_HPM0_FPD} Slave /$esclavo Clk_master $reloj \
      Clk_slave Auto Clk_xbar Auto intc_ip {Auto} master_apm {0}] \
      [get_bd_intf_pins $esclavo]
}
# los dos maestros del DMA comparten una SmartConnect hacia HP0
foreach maestro {dma/M_AXI_MM2S dma/M_AXI_S2MM} \
        intc {{New AXI SmartConnect} /axi_smc} {
  apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config [list \
      Master /$maestro Slave {/ps/S_AXI_HP0_FPD} Clk_master $reloj \
      Clk_slave Auto Clk_xbar Auto intc_ip $intc master_apm {0}] \
      [get_bd_intf_pins ps/S_AXI_HP0_FPD]
}
# las dos interrupciones del DMA al PS
set irq [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq]
set_property CONFIG.NUM_PORTS {2} $irq
connect_bd_net [get_bd_pins dma/mm2s_introut] [get_bd_pins irq/In0]
connect_bd_net [get_bd_pins dma/s2mm_introut] [get_bd_pins irq/In1]
connect_bd_net [get_bd_pins irq/dout] [get_bd_pins ps/pl_ps_irq0]

assign_bd_address
validate_bd_design
save_bd_design
catch {write_bd_layout -force -format svg -orientation landscape $sal/kr260_bd.svg}
foreach c [get_bd_cells] {
    puts "CELDA [get_property NAME $c] [get_property VLNV $c]"
}
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {
    puts "DIRECCION [get_property NAME $s] [get_property OFFSET $s]\
 [get_property RANGE $s]"
}

# 5) envoltorio, síntesis, implementación y bitstream
set bd [get_files kr260.bd]
make_wrapper -files $bd -top
set gen $sal/proyecto/kr260_estereo.gen/sources_1/bd/kr260
add_files -norecurse $gen/hdl/kr260_wrapper.v
set_property top kr260_wrapper [current_fileset]
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1
report_utilization -file $sal/util.txt
report_utilization -hierarchical -file $sal/util_jerarquia.txt
report_timing_summary -file $sal/tiempos.txt
file copy -force [glob $sal/proyecto/kr260_estereo.runs/impl_1/*.bit] $sal/kr260.bit
file copy -force [glob $gen/hw_handoff/kr260.hwh] $sal/kr260.hwh
write_hw_platform -fixed -include_bit -force $sal/kr260.xsa
