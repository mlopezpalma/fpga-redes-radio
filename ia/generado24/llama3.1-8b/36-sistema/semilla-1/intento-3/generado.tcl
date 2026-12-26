# Configurar parámetros generales
set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name sistema -dir /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/llama3.1-8b/36-sistema/s1-k2/salida

# Abrir el proyecto
open_project sistema.xpr

# Agregar IPs al diseño
add_files -fileset [get_filesets sources_1] $argv[0]/libro-fpga/libro/c8b10b_axi/1.0/c8b10b_axi.xci
add_files -fileset [get_filesets sources_1] $argv[0]/libro-fpga/libro/alineador_axi/1.0/alineador_axi.xci

# Crear el bloque de diseño
create_bd_design -name my_design

# Agregar los bloques de diseño
create_bd_cell -type ip -reference c8b10b_axi $argv[2]/c8b10b_axi
create_bd_cell -type ip -reference alineador_axi $argv[2]/alineador_axi

# Crear el enlace entre las IPs
add_files -fileset [get_filesets sources_1] $argv[3]
create_bd_cell -type module -reference enlace $argv[2]/enlace
set_property DESFASE 3 [get_bd_cells enlace]

# Conectar los flujos de datos
connect_bd_intf_net m_axis_cod $argv[2]/c8b10b_axi/s_axis
connect_bd_intf_net m_axis_al $argv[2]/alineador_axi/s_axis_x
connect_bd_intf_net m_axis $argv[2]/enlace/s_axis

# Conectar los flujos de datos del alineador y el enlace
connect_bd_intf_net sal $argv[2]/alineador_axi/sal
connect_bd_intf_net coma $argv[2]/alineador_axi/coma
connect_bd_intf_net sal $argv[2]/enlace/sal
connect_bd_intf_net coma $argv[2]/enlace/coma

# Conectar la interrupción del codificador al PS
connect_bd_intf_net irq $argv[2]/c8b10b_axi/irq pl_ps_irq0

# Crear el PS y configurarlo con el preset de la placa
apply_bd_automation -interface clk -name auto_pl_clk0 -type input_reg clk [get_bd_pins zynq_ultra_ps_e/pl_clk0]
apply_bd_automation -interface reset -name auto_pl_reset -type input_reg reset [get_bd_pins zynq_ultra_ps_e/peripheral_aresetn]

# Crear el AXI SmartConnect y configurarlo con la salida por IP
create_bd_cell -type ip -reference axi_smartconnect $argv[2]/axi_smartconnect
set_property address 0x40000000 [get_bd_cells axi_smartconnect]
set_property address 0x80000000 [get_bd_cells c8b10b_axi]
set_property address 0xC0000000 [get_bd_cells alineador_axi]

# Crear los puertos externos para los flujos que no van a otra IP
make_bd_intf_pins_external -interface m_axis_cod $argv[2]/c8b10b_axi/m_axis_cod
make_bd_intf_pins_external -interface m_axis_al $argv[2]/alineador_axi/m_axis_al
make_bd_intf_pins_external -interface m_axis $argv[2]/enlace/m_axis

# Crear los puertos externos para los conduits
make_bd_pins_external -name sal $argv[2]/alineador_axi/sal
make_bd_pins_external -name coma $argv[2]/alineador_axi/coma

# Asignar la dirección de memoria a cada IP
assign_bd_address [get_bd_cells c8b10b_axi] 0x80000000
assign_bd_address [get_bd_cells alineador_axi] 0xC0000000
assign_bd_address [get_bd_cells enlace] 0x10000000

# Validar el diseño sin errores
validate_bd_design -design my_design

# Exportar el diseño a un archivo de proyecto
export_project -fileset [get_filesets sources_1] -force -no_build sistema.xpr
