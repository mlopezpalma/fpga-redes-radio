set_param general.maxThreads 4

# Obtener los argumentos del comando
set repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

# Crear un proyecto nuevo con la pila de hardware específica
create_project -name kv260_design -force -part xck26-sfvc784-2LV-c

# Abrir el diseño de bloques (si no existe, Vivado creará uno vacío)
open_bd_design ./kv260.bd

# Configurar los parámetros del zynq_ultra_ps_e
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} \
                    CONFIG.PS_S_AXI_ACLK {pl_clk0} \
                    CONFIG.PS_S_AXI_ARESETN {peripheral_aresetn} \
                    CONFIG.PS_M_AXI_HPM0_FPD {M_AXI_HPM0_FPD} \
                    CONFIG.PS_IRQ {pl_ps_irq0}] [get_bd_cells zynq_ultra_ps_e]

# Configurar el proc_sys_reset
set_property -dict [list CONFIG.C_RESET_ASSERTION_WIDTH {1} \
                    CONFIG.C_RESET_DEASSERTION_WIDTH {1}] [get_bd_cells proc_sys_reset]

# Agregar un SmartConnect para conectar los bloques
apply_bd_automation -interface ace -name auto_generated_smartconnect0 -type smartconnect -filter "TYPE == smartconnect" [get_bd_ip_sources /lib/ip/SmartConnect/smartconnect_0] [get_bd_intf_free_pins M_AXI_HPM0_FPD]

# Agregar un arbitro AXI
apply_bd_automation -interface ace -name auto_generated_smartconnect1 -type smartconnect -filter "TYPE == smartconnect" [get_bd_ip_sources /lib/ip/SmartConnect/smartconnect_0] [get_bd_intf_free_pins s_axi]

# Agregar el libro-fpga:libro:arbitro_axi:1.0
apply_bd_automation -interface ace -name auto_generated_smartconnect2 -type smartconnect -filter "TYPE == smartconnect" [get_bd_ip_sources /lib/ip/SmartConnect/smartconnect_0] [get_bd_intf_free_pins s_axi]

# Agregar el libro-fpga:libro:arbitro_axi:1.0
apply_bd_automation -interface ace -name auto_generated_smartconnect3 -type smartconnect -filter "TYPE == smartconnect" [get_bd_ip_sources /lib/ip/SmartConnect/smartconnect_0] [get_bd_intf_free_pins M_AXI_HPM0_FPD]

# Agregar un axi_gpio
apply_bd_automation -interface ace -name auto_generated_axi_gpio -type axigpio -filter "TYPE == axigpio" [get_bd_ip_sources /lib/ip/SmartConnect/smartconnect_0] [get_bd_intf_free_pins s_axi]

# Configurar los parámetros del axi_gpio
set_property -dict [list CONFIG.C_GPIO_WIDTH {4} \
                    CONFIG.C_S_AXI_ID_WIDTH {32}] [get_bd_cells axi_gpio_1]
set_property -dict [list CONFIG.C_GPIO_WIDTH {4} \
                    CONFIG.C_S_AXI_ID_WIDTH {32}] [get_bd_cells axi_gpio_2]

# Conectar los conduits del árbitro
connect_bd_net [get_bd_intf_pins arbitro_0/s_axi] [get_bd_intf_pins axi_gpio_1/S_AXI]
connect_bd_net [get_bd_intf_pins arbitro_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_gpio_2/S_AXI]

# Asignar direcciones a los bloques
assign_bd_address -net [get_bd_intf_pins arbitro_0/s_axi] -range 0x00000000 -size 32
assign_bd_address -net [get_bd_intf_pins axi_gpio_1/S_AXI] -range 0x10000000 -size 32

# Validar el diseño
validate_bd_design

# Guardar el proyecto
save_bd_design
