# 13a-axi-lite en la Kria KV260: diseño de bloques en Tcl hasta el bitstream.
#   vivado -mode batch -source kv260_bd.tcl -tclargs <carpeta de salida>
# PS de Zynq UltraScale+ con la configuración de la placa (DDR, MIO, relojes),
# M_AXI_HPM0_FPD de 32 bits, pl_clk0 a 100 MHz y el periférico de 13a
# como «module reference» (el Verilog del banco, sin empaquetarlo como IP).
set aqui [file normalize [file dirname [info script]]]
set sal  [file normalize [lindex $argv 0]]
create_project kv260_axi $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
add_files [file join $aqui .. rtl axi_lite_mac.v]
create_bd_design kv260

# 1) el procesador, con el preajuste de la placa
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps
set_property -dict [list \
    CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps

# 2) el periférico y la conexión automática: interconexión y reset
create_bd_cell -type module -reference axi_lite_mac mac
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Master {/ps/M_AXI_HPM0_FPD} Slave {/mac/s_axi} \
    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    intc_ip {New AXI SmartConnect} master_apm {0}} [get_bd_intf_pins mac/s_axi]

# 3) el mapa de direcciones: 4 KiB en 0xA000_0000
assign_bd_address
set seg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] \
    -filter {NAME =~ *mac*}]
set_property offset 0xA0000000 $seg
set_property range 4K $seg
validate_bd_design
save_bd_design
catch {write_bd_layout -force -format svg -orientation landscape $sal/kv260_bd.svg}
foreach c [get_bd_cells] {
    puts "CELDA [get_property NAME $c] [get_property VLNV $c]"
}
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {
    puts "DIRECCION [get_property NAME $s] [get_property OFFSET $s]\
 [get_property RANGE $s]"
}

# 4) envoltorio, síntesis, implementación y bitstream
set bd [get_files kv260.bd]
make_wrapper -files $bd -top
set gen $sal/proyecto/kv260_axi.gen/sources_1/bd/kv260
add_files -norecurse $gen/hdl/kv260_wrapper.v
set_property top kv260_wrapper [current_fileset]
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1
open_run impl_1
report_utilization -file $sal/util.txt
report_utilization -hierarchical -file $sal/util_jerarquia.txt
report_timing_summary -file $sal/tiempos.txt
file copy -force [glob $sal/proyecto/kv260_axi.runs/impl_1/*.bit] $sal/kv260.bit
file copy -force [glob $gen/hw_handoff/kv260.hwh] $sal/kv260.hwh
write_hw_platform -fixed -include_bit -force $sal/kv260.xsa
