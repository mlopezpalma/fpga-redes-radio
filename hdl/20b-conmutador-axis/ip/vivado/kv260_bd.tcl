# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 20b-conmutador-axis: la IP en un diseño de bloques de la Kria KV260, para que Vivado lo valide:
# PS (M_AXI_HPM0_FPD, pl_clk0 a 100 MHz) → SmartConnect → IP; reset del Processor System Reset;
# otros dominios de reloj, de pl_clk1, pl_clk2…, cada uno con su reset; un flujo de entrada y uno de salida
# del mismo ancho, en lazo por un axis_data_fifo; los demás y los conduits, a puertos externos;
# interrupciones a pl_ps_irq0. Sin bitstream.
#   vivado -mode batch -source kv260_bd.tcl -tclargs <repositorio de IP> <carpeta de salida>
set_param general.maxThreads 4
if {![info exists ip_dir]} { set ip_dir [file normalize [lindex $argv 0]] }
if {![info exists sal]} { set sal [file normalize [lindex $argv 1]] }
create_project kv260_conmutador $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ip_dir [current_project]
update_ip_catalog
create_bd_design kv260
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps
set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__USE__IRQ0 {0} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps
create_bd_cell -type ip -vlnv libro-fpga:libro:conmutador_axi:1.0 conmutador_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Master {/ps/M_AXI_HPM0_FPD} Slave {/conmutador_0/s_axi} \
    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    intc_ip {New AXI SmartConnect} master_apm {0}} [get_bd_intf_pins conmutador_0/s_axi]
# reloj y reset que la automatización ha dado a la IP
set reloj() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins conmutador_0/aclk]] -filter {DIR == O}]
set rstn() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins conmutador_0/aresetn]] -filter {DIR == O}]
make_bd_intf_pins_external -name s_axis_x0_0 [get_bd_intf_pins conmutador_0/s_axis_x0]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports s_axis_x0_0]
make_bd_intf_pins_external -name s_axis_x1_0 [get_bd_intf_pins conmutador_0/s_axis_x1]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports s_axis_x1_0]
make_bd_intf_pins_external -name s_axis_x2_0 [get_bd_intf_pins conmutador_0/s_axis_x2]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports s_axis_x2_0]
make_bd_intf_pins_external -name s_axis_x3_0 [get_bd_intf_pins conmutador_0/s_axis_x3]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports s_axis_x3_0]
make_bd_intf_pins_external -name m_axis_y0_0 [get_bd_intf_pins conmutador_0/m_axis_y0]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports m_axis_y0_0]
make_bd_intf_pins_external -name m_axis_y1_0 [get_bd_intf_pins conmutador_0/m_axis_y1]
set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj()] [get_bd_intf_ports m_axis_y1_0]
assign_bd_address
# 4 KiB por IP, como en el capítulo 21 (Vivado da 64 KiB si no se le dice)
foreach sg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] -filter {NAME =~ *conmutador_0*}] {
    if {[get_property RANGE $sg] > 4096 && [get_property RANGE $sg] <= 65536} { catch {set_property range 4K $sg} }
}
set validado [expr {[catch {validate_bd_design} msg] == 0}]
save_bd_design
