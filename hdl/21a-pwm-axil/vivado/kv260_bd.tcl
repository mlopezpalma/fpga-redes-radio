# 21a-pwm-axil en la Kria KV260: diseño de bloques con el IP empaquetado.
#   vivado -mode batch -source kv260_bd.tcl -tclargs <repo de IP> <salida>
# Zynq UltraScale+ PS -> SmartConnect -> pwm_axil; irq a pl_ps_irq0.
# No se ha ejecutado aquí: comprobar en la placa (ver MEDIDAS.md).
set_param general.maxThreads 4
set ip  [file normalize [lindex $argv 0]]
set sal [file normalize [lindex $argv 1]]
create_project kv260_pwm $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ip [current_project]
update_ip_catalog
create_bd_design kv260

# 1) el procesador duro, con el preajuste de la placa y pl_clk0 a 100 MHz
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
    -config {apply_board_preset "1"} $ps
set_property -dict [list \
    CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \
    CONFIG.PSU__USE__IRQ0 {1} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps

# 2) el IP propio, del catálogo, y la conexión automática (SmartConnect)
create_bd_cell -type ip -vlnv libro-fpga:libro:pwm_axil:1.0 pwm
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Master {/ps/M_AXI_HPM0_FPD} Slave {/pwm/s_axi} \
    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    intc_ip {New AXI SmartConnect} master_apm {0}} [get_bd_intf_pins pwm/s_axi]
connect_bd_net [get_bd_pins pwm/irq] [get_bd_pins ps/pl_ps_irq0]
create_bd_port -dir O -from 3 -to 0 pwm_o
connect_bd_net [get_bd_pins pwm/pwm_o] [get_bd_ports pwm_o]

# 3) 4 KiB en 0xA000_0000 (la ventana mínima del editor de direcciones)
assign_bd_address
set seg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] \
    -filter {NAME =~ *pwm*}]
set_property offset 0xA0000000 $seg
set_property range 4K $seg
validate_bd_design
save_bd_design

# 4) envoltorio y bitstream; las patillas de pwm_o van en un XDC de la
#    portadora (PMOD de la KV260), que no se incluye: comprobar en la placa
make_wrapper -files [get_files kv260.bd] -top
add_files -norecurse \
    $sal/proyecto/kv260_pwm.gen/sources_1/bd/kv260/hdl/kv260_wrapper.v
set_property top kv260_wrapper [current_fileset]
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1
report_utilization -hierarchical -file $sal/util_jerarquia.txt
write_hw_platform -fixed -include_bit -force $sal/kv260_pwm.xsa
