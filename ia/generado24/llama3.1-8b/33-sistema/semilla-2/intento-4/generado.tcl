# Establecer parámetros generales
set_param general.maxThreads 4

# Abrir proyecto existente o crear uno nuevo en la carpeta indicada
open_project [lindex $argv 1]/kv260_soc.xpr

# Si el proyecto no existe, crea uno nuevo
if {[file exists [lindex $argv 1]/kv260_soc.xpr]} {
    # Si el proyecto ya existe, elimina su contenido y vuelve a abrirlo
    delete_project -force
}

# Seleccionar la plataforma de diseño
current_board xilinx.com:kv260_som:part0:1.4

# Crear un sistema de IP del libro con AXI4-Stream
create_bd_design -name libro_system

# Agregar las IP necesarias al sistema de IP
add_bd_cell -type ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0 captura_dvp_axi_0 -bus_type {AXI4Stream}
add_bd_cell -type ip [lindex $argv 0]/libro-fpga/libro/mediana_axi/1.0 mediana_axi_0 -bus_type {AXI4Stream}
add_bd_cell -type ip [lindex $argv 0]/libro-fpga/libro/sobel_axi/1.0 sobel_axi_0 -bus_type {AXI4Stream}
add_bd_cell -type ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0 centroide_axi_0 -bus_type {AXI4Stream}

# Conectar los flujos de datos entre las IP
connect_bd_intf_net -net captura_dvp_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins mediana_axi_0_S_AXIS_s_axis_x]
connect_bd_intf_net -net mediana_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins sobel_axi_0_S_AXIS_s_axis_x]
connect_bd_intf_net -net sobel_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins centroide_axi_0_S_AXIS_s_axis_x]

# Conectar la interrupción del centroide a pl_ps_irq0
connect_bd_intf_net -net centroide_axi_0_IRQ irq_pl_ps_irq0

# Crear un axis_data_fifo con dos relojes
create_bd_cell -type ip xilinx.com:ip:axis_data_fifo_rtl:2.1 axis_data_fifo_0 -bus_type {AXI4Stream}
set_property -dict [list CONFIG.ACLK_ASYNC 1 CONFIG.AWIDTH 32 CONFIG.DWIDTH 8 CONFIG.FULL_DWIDTH_ONLY false CONFIG.HANDLE_RESET true] [get_bd_cells axis_data_fifo_0]

# Conectar el flujo de datos entre la captura y el axis_data_fifo
connect_bd_intf_net -net captura_dvp_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axis_data_fifo_0_S_AXIS_s_axis_aclk]
connect_bd_intf_net -net mediana_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axis_data_fifo_0_S_AXIS_s_axis_aclk]

# Crear un PS zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip xilinx.com:ip:zynq_ultra_ps_e:2.1 zynq_ultra_ps_e_0

# Conectar los relojes y resets del PS a las IP correspondientes
set_property -dict [list CONFIG.PPS_CLK 100] [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_intf_net -net pclk [get_bd_intf_pins zynq_ultra_ps_e_0_FIXED_IO_PCLK]
connect_bd_intf_net -net pl_clk0 [get_bd_intf_pins zynq_ultra_ps_e_0_FIXED_IO_PL_CLK0]
set_property -dict [list CONFIG.PPS_RST 1] [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_intf_net -net pclk_aresetn [get_bd_intf_pins zynq_ultra_ps_e_0_FIXED_IO_PCLK_ARESETN]

# Crear un AXI SmartConnect con una salida por IP hacia su s_axi
create_bd_cell -type ip xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0

# Conectar los relojes y resets del AXI SmartConnect a las IP correspondientes
set_property -dict [list CONFIG.ACLK 100] [get_bd_cells axi_smartconnect_0]
connect_bd_intf_net -net pl_clk0 [get_bd_intf_pins axi_smartconnect_0_ACLK]
set_property -dict [list CONFIG.ARST 1] [get_bd_cells axi_smartconnect_0]
connect_bd_intf_net -net pclk_aresetn [get_bd_intf_pins axi_smartconnect_0_ARST]

# Conectar los flujos de datos entre las IP y el AXI SmartConnect
connect_bd_intf_net -net captura_dvp_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axi_smartconnect_0_S_AXI]
connect_bd_intf_net -net mediana_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axi_smartconnect_0_S_AXI]
connect_bd_intf_net -net sobel_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axi_smartconnect_0_S_AXI]
connect_bd_intf_net -net centroide_axi_0_M_AXIS_m_axis_y [get_bd_intf_pins axi_smartconnect_0_S_AXI]

# Conectar los flujos de datos que no van a otra IP a puertos externos
make_bd_intf_pins_external -intf_pins [get_bd_intf_pins axis_data_fifo_0_M_AXIS_m_axis_y]
make_bd_intf_pins_external -intf_pins [get_bd_intf_pins centroide_axi_0_IRQ]

# Conectar los conduits a puertos
make_bd_pins_external -pins [get_bd_pins vsync]
make_bd_pins_external -pins [get_bd_pins href]
make_bd_pins_external -pins [get_bd_pins d[7:0]]

# Asignar la dirección de cada IP en el mapa de M_AXI_HPM0_FPD
assign_bd_address -interface m_axi -addr 0x00000000 [get_bd_cells captura_dvp_axi_0]
assign_bd_address -interface m_axi -addr 0x04000000 [get_bd_cells mediana_axi_0]
assign_bd_address -interface m_axi -addr 0x08000000 [get_bd_cells sobel_axi_0]
assign_bd_address -interface m_axi -addr 0x0c000000 [get_bd_cells centroide_axi_0]

# Validar el diseño sin errores
validate_bd_design

# Guardar el proyecto
save_project_as [lindex $argv 1]/kv260_soc.xpr
