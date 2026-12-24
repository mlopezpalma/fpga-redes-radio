# GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
# 05c-fifo-asincrona: la IP en un diseño de bloques de la Kria KV260, para que Vivado lo valide:
# PS (M_AXI_HPM0_FPD, pl_clk0 a 100 MHz) → SmartConnect → IP; reset del Processor System Reset;
# otros dominios de reloj, de pl_clk1, pl_clk2…, cada uno con su reset; un flujo de entrada y uno de salida
# del mismo ancho, en lazo por un axis_data_fifo; los demás y los conduits, a puertos externos;
# interrupciones a pl_ps_irq0. Sin bitstream.
#   vivado -mode batch -source kv260_bd.tcl -tclargs <repositorio de IP> <carpeta de salida>
set_param general.maxThreads 4
if {![info exists ip_dir]} { set ip_dir [file normalize [lindex $argv 0]] }
if {![info exists sal]} { set sal [file normalize [lindex $argv 1]] }
create_project kv260_fifo_asinc $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ip_dir [current_project]
update_ip_catalog
create_bd_design kv260
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps
set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__USE__IRQ0 {0} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__FPGA_PL1_ENABLE {1} CONFIG.PSU__CRL_APB__PL1_REF_CTRL__FREQMHZ {150} \
    CONFIG.PSU__FPGA_PL2_ENABLE {1} CONFIG.PSU__CRL_APB__PL2_REF_CTRL__FREQMHZ {75} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps
create_bd_cell -type ip -vlnv libro-fpga:libro:fifo_asinc_axi:1.0 fifo_asinc_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Master {/ps/M_AXI_HPM0_FPD} Slave {/fifo_asinc_0/s_axi} \
    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    intc_ip {New AXI SmartConnect} master_apm {0}} [get_bd_intf_pins fifo_asinc_0/s_axi]
# reloj y reset que la automatización ha dado a la IP
set reloj() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins fifo_asinc_0/aclk]] -filter {DIR == O}]
set rstn() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins fifo_asinc_0/aresetn]] -filter {DIR == O}]
# dominio wclk: ps/pl_clk1 a 150 MHz con su Processor System Reset
set rr [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_wclk]
connect_bd_net [get_bd_pins ps/pl_clk1] [get_bd_pins rst_wclk/slowest_sync_clk] [get_bd_pins fifo_asinc_0/wclk]
connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins rst_wclk/ext_reset_in]
connect_bd_net [get_bd_pins rst_wclk/peripheral_aresetn] [get_bd_pins fifo_asinc_0/wclk_aresetn]
set reloj(wclk) [get_bd_pins ps/pl_clk1]
set rstn(wclk) [get_bd_pins rst_wclk/peripheral_aresetn]
# dominio rclk: ps/pl_clk2 a 75 MHz con su Processor System Reset
set rr [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_rclk]
connect_bd_net [get_bd_pins ps/pl_clk2] [get_bd_pins rst_rclk/slowest_sync_clk] [get_bd_pins fifo_asinc_0/rclk]
connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins rst_rclk/ext_reset_in]
connect_bd_net [get_bd_pins rst_rclk/peripheral_aresetn] [get_bd_pins fifo_asinc_0/rclk_aresetn]
set reloj(rclk) [get_bd_pins ps/pl_clk2]
set rstn(rclk) [get_bd_pins rst_rclk/peripheral_aresetn]
# un flujo de entrada y uno de salida del mismo formato: m_axis_y → axis_data_fifo → s_axis_x
set fifo [create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo lazo_fifo]
set_property CONFIG.FIFO_DEPTH {16} $fifo
set_property CONFIG.IS_ACLK_ASYNC {1} $fifo
connect_bd_intf_net [get_bd_intf_pins fifo_asinc_0/m_axis_y] [get_bd_intf_pins lazo_fifo/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins lazo_fifo/M_AXIS] [get_bd_intf_pins fifo_asinc_0/s_axis_x]
connect_bd_net $reloj(rclk) [get_bd_pins lazo_fifo/s_axis_aclk]
connect_bd_net $rstn(rclk) [get_bd_pins lazo_fifo/s_axis_aresetn]
connect_bd_net $reloj(wclk) [get_bd_pins lazo_fifo/m_axis_aclk]
assign_bd_address
# 4 KiB por IP, como en el capítulo 21 (Vivado da 64 KiB si no se le dice)
foreach sg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] -filter {NAME =~ *fifo_asinc_0*}] {
    if {[get_property RANGE $sg] > 4096 && [get_property RANGE $sg] <= 65536} { catch {set_property range 4K $sg} }
}
set validado [expr {[catch {validate_bd_design} msg] == 0}]
save_bd_design
