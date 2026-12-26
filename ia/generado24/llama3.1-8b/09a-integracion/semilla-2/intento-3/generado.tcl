set_param general.maxThreads 4

# Crear proyecto
create_project -name kv260 -part xck26-sfvc784-2LV-c

# Abrir el repositorio de IP
open_repo -ip_repo [lindex $argv 0] -out_repo [lindex $argv 1]

# Agregar la placa al proyecto
add_board_part -board_name "kv260_som" -board_part_number "part0" -revision "1.4"

# Crear un diseño de bloques kv260
create_bd_design -name kv260 -design_name kv260

# Agregar componentes a la interfaz del zynq_ultra_ps_e (preset de la placa)
apply_board_part -interface 0
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} \
                     CONFIG.pl_clk0 {100 MHz} \
                     CONFIG.pl_ps_irq0 {Enabled}] -object zynq_ultra_ps_e_0

# Agregar proc_sys_reset y SmartConnect
add_bd_cell -type ip -reference xilinx.com:interface:proc_sys_reset_rtl:1.5.0 -name psu_reset_sync
apply_bd_automation -target_interface {psu_reset_sync/S_AXI} -flow {Part:axi/proc_sys_reset} -interface {psu_reset_sync/S_AXI}
add_bd_cell -type ip -reference xilinx.com:interface:smartconnect_rtl:1.0 -name smartconnect_0
apply_bd_automation -target_interface {smartconnect_0/M00_AXI} -flow {Part:axi/proc_sys_reset} -interface {psu_reset_sync/S_AXI}
apply_bd_automation -target_interface {smartconnect_0/S00_AXI} -flow {Part:axi/zynq_ultra_ps_e} -interface {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD}

# Agregar arbitro
add_bd_cell -type ip -reference libro-fpga:libro:arbitro_axi:1.0 -name arbitro_0
apply_bd_automation -target_interface {arbitro_0/s_axi} -flow {Part:axi/proc_sys_reset} -interface {psu_reset_sync/S_AXI}
apply_bd_automation -target_interface {arbitro_0/M00_AXI} -flow {Part:axi/smartconnect} -interface {smartconnect_0/M00_AXI}

# Agregar axi_gpio
add_bd_cell -type ip -reference xilinx.com:ip:axi_gpio_rtl:2.1 -name gpio_0
apply_bd_automation -target_interface {gpio_0/S_AXI} -flow {Part:axi/smartconnect} -interface {smartconnect_0/S00_AXI}
set_property -dict [list CONFIG.GPIO_0_IP_CORE_INFO {GPIO_0}] -object gpio_0

# Conectar conduits del árbitro
connect_bd_net -net {arbitro_0/req} -from_pin {gpio_0/gpio_0_I/O_TDATA}
connect_bd_net -net {arbitro_0/gnt} -to_pin {gpio_0/gpio_0_I/O_TVALID}

# Asignar direcciones
assign_bd_address -interface {smartconnect_0/M00_AXI} -address 0x40000000

# Validar diseño
validate_bd_design

# Guardar proyecto
save_bd_design
