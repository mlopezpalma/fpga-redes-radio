set_param general.maxThreads 4

# Cargar repositorio y carpeta del proyecto
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Crear un nuevo proyecto en Vivado
create_project -name kv260_proj -part xck26-sfvc784-2LV-c -force

# Importar IP del repositorio
add_files -norecurse -fileset sources_1 ${repo}/libro-fpga/libro/pdm_pcm_axi/1.0/ip/pdm_pcm_axi_0/pdm_pcm_axi_0.xci
add_files -norecurse -fileset sources_1 ${repo}/libro-fpga/libro/fir_axi/1.0/ip/fir_axi_0/fir_axi_0.xci
add_files -norecurse -fileset sources_1 ${repo}/libro-fpga/libro/eco_axi/1.0/ip/eco_axi_0/eco_axi_0.xci
add_files -norecurse -fileset sources_1 ${repo}/libro-fpga/libro/sonometro_axi/1.0/ip/sonometro_axi_0/sonometro_axi_0.xci

# Crear el bloque de diseño
create_bd_design -name kv260_design

# Agregar PS y Zynq UltraPS
add_zynq_ultra_ps_e -type zynqUltrascalePl -config.preset xck26-sfvc784-2LV-c -config.enableclkwiz reset_true [get_bd_pins pl_clk0]

# Agregar M_AXI_HPM0_FPD y configurarlo con 32 bits
make_bd_intf_pins_external -from_block m_axi_hpm0_fpd -to_pin M00_AXI -master true

# Agregar AXI SmartConnect
add_bd_interface -bus_type axi -interface_name s_axi -bus_config {AXIMaster} -bus_size {32}
connect_bd_intf_net [get_bd_intf_pins s_axi] [get_bd_intf_pins m_axi_hpm0_fpd/M00_AXI]

# Agregar Processor System Reset
add_bd_interface -bus_type rst -interface_name rst_reset -bus_size {1}

# Conectar las IP al PS y Zynq UltraPS
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi_0/S_AXIS] [get_bd_intf_pins m_axis_y]
connect_bd_intf_net [get_bd_intf_pins fir_axi_0/M_AXIS_Y] [get_bd_intf_pins s_axis_x]
connect_bd_intf_net [get_bd_intf_pins eco_axi_0/M_AXIS_Y] [get_bd_intf_pins s_axis_x]
connect_bd_intf_net [get_bd_intf_pins sonometro_axi_0/S_AXIS_X] [get_bd_intf_pins m_axis_y]

# Conectar las interrupciones
add_concat -name xlconcat_0
set_property -dict [list CONFIG.CONCAT_TYPE {XLCONCAT} CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_nets pdm_pcm_axi_0/IRQ] [get_bd_pins xlconcat_0/I1]
connect_bd_net [get_bd_nets fir_axi_0/IRQ] [get_bd_pins xlconcat_0/I2]
set_property -dict [list CONFIG.CONCAT_TYPE {XLCONCAT} CONFIG.NUM_PORTS {1}] [get_bd_cells pl_ps_irq0]
connect_bd_net [get_bd_nets xlconcat_0/O] [get_bd_pins pl_ps_irq0/IRQ]

# Conectar los conduits
make_bd_pins_external -from_block pdm_clk -to_pin PDM_CLK
make_bd_pins_external -from_block pdm_dat -to_pin PDM_DAT

# Asignar direcciones a las IP
assign_bd_address [get_bd_intf_pins m_axi_hpm0_fpd/M00_AXI] [get_bd_addr_segs /proc_sys_reset_1/S_AXI/LICACK]

# Validar el diseño sin errores
validate_bd_design -design kv260_design

# Exportar el diseño a un archivo xpr
export_project -file ${project_dir}/kv260_proj.xpr -vhd true -check_synthesis true
