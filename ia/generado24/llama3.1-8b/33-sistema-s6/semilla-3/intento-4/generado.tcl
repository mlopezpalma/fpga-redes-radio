# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga la plataforma de la Kria KV260
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Define el repositorio y la carpeta del proyecto como argumentos
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Carga las IP del repositorio especificado en el primer argumento
add_files -norecurse ${repo}/libro-fpga/libro-captura_dvp_axi.xci
add_files -norecurse ${repo}/libro-fpga/libro-ecualizacion_axi.xci
add_files -norecurse ${repo}/libro-fpga/libro-convolucion_axi.xci
add_files -norecurse ${repo}/libro-fpga/libro-morfologia_axi.xci
add_files -norecurse ${repo}/libro-fpga/libro-morfologia_axi.xci
add_files -norecurse ${repo}/libro-fpga/libro-centroide_axi.xci

# Crea el diseño de bloques
create_bd_design -name kv260_design

# Agrega los componentes del diseño
add_bd_cell -type ip libro_fpga_libro_captura_dvp_axi_0
add_bd_cell -type ip libro_fpga_libro_ecualizacion_axi_0
add_bd_cell -type ip libro_fpga_libro_convolucion_axi_0
add_bd_cell -type ip libro_fpga_libro_morfologia_axi_0
add_bd_cell -type ip libro_fpga_libro_morfologia_axi_1
add_bd_cell -type ip libro_fpga_libro_centroide_axi_0

# Conecta los componentes con los flujos de datos
connect_bd_intf_net -net [get_bd_nets m_axis_y_0] [get_bd_intf_pins libro_fpga_libro_captura_dvp_axi_0/m_axis_y]
connect_bd_intf_net -net [get_bd_nets s_axis_x_fifo_0] [get_bd_intf_pins libro_fpga_libro_ecualizacion_axi_0/s_axis_x]
connect_bd_intf_net -net [get_bd_nets m_axis_y_1] [get_bd_intf_pins libro_fpga_libro_convolucion_axi_0/m_axis_y]
connect_bd_intf_net -net [get_bd_nets s_axis_x_fifo_1] [get_bd_intf_pins libro_fpga_libro_morfologia_axi_0/s_axis_x]
connect_bd_intf_net -net [get_bd_nets m_axis_y_2] [get_bd_intf_pins libro_fpga_libro_morfologia_axi_1/m_axis_y]
connect_bd_intf_net -net [get_bd_nets s_axis_x_centroide] [get_bd_intf_pins libro_fpga_libro_centroide_axi_0/s_axis_x]

# Conecta las interrupciones
connect_bd_intf_net -net [get_bd_nets irq_0] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net -net [get_bd_nets irq_1] [get_bd_intf_pins xlconcat_0/In1]

# Conecta los componentes a la plataforma
add_bd_interface -name M_AXI_HPM0_FPD -type axi4_master
add_bd_interface -name S_AXIS_FIFO -type axi4_stream

# Conecta los componentes a la plataforma (continuación)
connect_bd_intf_net -net [get_bd_nets M_AXI_HPM0_FPD] [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD]
connect_bd_intf_net -net [get_bd_nets pl_clk0] [get_bd_intf_pins libro_fpga_libro_convolucion_axi_0/m_axis_aclk]
connect_bd_intf_net -net [get_bd_nets peripheral_aresetn] [get_bd_intf_pins libro_fpga_libro_centroide_axi_0/pclk_aresetn]

# Conecta los flujos de datos a puertos externos
make_bd_intf_pins_external -intf_s [get_bd_intf_pins libro_fpga_libro_captura_dvp_axi_0/m_axis_y]
make_bd_intf_pins_external -intf_s [get_bd_intf_pins libro_fpga_libro_ecualizacion_axi_0/s_axis_x]
make_bd_intf_pins_external -intf_s [get_bd_intf_pins libro_fpga_libro_convolucion_axi_0/m_axis_y]
make_bd_intf_pins_external -intf_s [get_bd_intf_pins libro_fpga_libro_morfologia_axi_0/m_axis_y]
make_bd_intf_pins_external -intf_s [get_bd_intf_pins libro_fpga_libro_centroide_axi_0/m_axis_res]

# Conecta los conduits a puertos
make_bd_pins_external -pin_s [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/vsync]
make_bd_pins_external -pin_s [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/href]
make_bd_pins_external -pin_s [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/d[7:0]]

# Asigna las direcciones de los componentes
assign_bd_address -intf_s [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_addr_segs /libro-fpga/libro/centroide_axi/s_axis_x]
assign_bd_address -intf_s [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_addr_segs /libro-fpga/libro/ecualizacion_axi/s_axis_x]
assign_bd_address -intf_s [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_addr_segs /libro-fpga/libro/convolucion_axi/m_axis_y]
assign_bd_address -intf_s [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_addr_segs /libro-fpga/libro/morfologia_axi/m_axis_y]
assign_bd_address -intf_s [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_addr_segs /libro-fpga/libro/centroide_axi/m_axis_res]

# Valida el diseño
validate_bd_design

# Aplica el preset de la placa
apply_bd_automation -interface axi_stream -name auto_pl_clk0 -type embedded -path /pl_clk0 -filter AUTO:axi_stream
apply_bd_automation -interface processor_system_reset -name auto_ps_reset -type embedded -path /processor_system_reset -filter AUTO:processor_system_reset

# Exporta el diseño a un archivo de proyecto
export_project -file kv260_design.xpr -force
