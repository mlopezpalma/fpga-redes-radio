# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 30a-i2s: la IP en un diseño de bloques de la Kria KV260, para que Vivado lo valide:
# PS (M_AXI_HPM0_FPD, pl_clk0 a 100 MHz) → SmartConnect → IP; reset del Processor System Reset;
# otros dominios de reloj, de pl_clk1, pl_clk2…, cada uno con su reset; un flujo de entrada y uno de salida
# del mismo ancho, en lazo por un axis_data_fifo; los demás y los conduits, a puertos externos;
# interrupciones a pl_ps_irq0. Sin bitstream.
#   vivado -mode batch -source kv260_bd.tcl -tclargs <repositorio de IP> <carpeta de salida>
set_param general.maxThreads 4
if {![info exists ip_dir]} { set ip_dir [file normalize [lindex $argv 0]] }
if {![info exists sal]} { set sal [file normalize [lindex $argv 1]] }
create_project kv260_i2s $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ip_dir [current_project]
update_ip_catalog
create_bd_design kv260
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps
set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__USE__IRQ0 {1} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps
create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 i2s_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Master {/ps/M_AXI_HPM0_FPD} Slave {/i2s_0/s_axi} \
    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    intc_ip {New AXI SmartConnect} master_apm {0}} [get_bd_intf_pins i2s_0/s_axi]
# reloj y reset que la automatización ha dado a la IP
set reloj() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins i2s_0/aclk]] -filter {DIR == O}]
set rstn() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins i2s_0/aresetn]] -filter {DIR == O}]
# un flujo de entrada y uno de salida del mismo formato: m_axis_rx → axis_data_fifo → s_axis_tx
set fifo [create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo lazo_fifo]
set_property CONFIG.FIFO_DEPTH {16} $fifo
connect_bd_intf_net [get_bd_intf_pins i2s_0/m_axis_rx] [get_bd_intf_pins lazo_fifo/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins lazo_fifo/M_AXIS] [get_bd_intf_pins i2s_0/s_axis_tx]
connect_bd_net $reloj() [get_bd_pins lazo_fifo/s_axis_aclk]
connect_bd_net $rstn() [get_bd_pins lazo_fifo/s_axis_aresetn]
make_bd_pins_external [get_bd_pins i2s_0/bclk]
make_bd_pins_external [get_bd_pins i2s_0/lrck]
make_bd_pins_external [get_bd_pins i2s_0/sd_out]
make_bd_pins_external [get_bd_pins i2s_0/sd_in]
connect_bd_net [get_bd_pins i2s_0/irq] [get_bd_pins ps/pl_ps_irq0]
assign_bd_address
# 4 KiB por IP, como en el capítulo 21 (Vivado da 64 KiB si no se le dice)
foreach sg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] -filter {NAME =~ *i2s_0*}] {
    if {[get_property RANGE $sg] > 4096 && [get_property RANGE $sg] <= 65536} { catch {set_property range 4K $sg} }
}
set validado [expr {[catch {validate_bd_design} msg] == 0}]
save_bd_design
