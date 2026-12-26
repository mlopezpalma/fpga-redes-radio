# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga las IP del repositorio
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Abre un nuevo proyecto en Vivado
create_project -name proyecto -part xck26-sfvc784-2LV-c -force

# Crea la instancia del PS zynq_ultra_ps_e con el preset de la placa
create_bd_design -name ps_zynq_ultra_ps_e
apply_bd_automation -interface clk -name auto_enabled_clk_wiz -param slice_num 0 -filter IP

# Carga las IP y crea los bloques
set c8b10b_axi [create_bd_cell -type ip -vlnv libro-fpga:libro:c8b10b_axi:1.0]
set alineador_axi [create_bd_cell -type ip -vlnv libro-fpga:libro:alineador_axi:1.0]
add_files $repo/libro-fpga/libro/c8b10b_axi/1.0/c8b10b_axi.xci
add_files $repo/libro-fpga/libro/alineador_axi/1.0/alineador_axi.xci

# Crea el bloque AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.0

# Conecta los señales de reloj y reset a cada IP
connect_bd_intf_net [get_bd_nets c8b10b_axi_aclk] [get_bd_pins ps_zynq_ultra_ps_e_clk_wiz_0_clk_in1]
connect_bd_intf_net [get_bd_nets c8b10b_axi_aresetn] [get_bd_pins ps_zynq_ultra_ps_e_rst_clk_wiz_0_rst_in1]

# Carga la IP del enlace y crea el bloque
add_files $repo/libro-fpga/libro/enlace/1.0/enlace.v
create_bd_cell -type module -reference enlace

# Conecta los señales de reloj y reset a cada IP
connect_bd_intf_net [get_bd_nets enlace_aclk] [get_bd_pins ps_zynq_ultra_ps_e_clk_wiz_0_clk_in1]
connect_bd_intf_net [get_bd_nets enlace_aresetn] [get_bd_pins ps_zynq_ultra_ps_e_rst_clk_wiz_0_rst_in1]

# Conecta los señales de datos a cada IP
connect_bd_intf_net [get_bd_nets c8b10b_axi_s_axi] [get_bd_pins alineador_axi_s_axi]
connect_bd_intf_net [get_bd_nets alineador_axi_s_axis_x] [get_bd_pins enlace_s_axis]
connect_bd_intf_net [get_bd_nets enlace_m_axis_al] [get_bd_pins alineador_axi_s_axis_x]
connect_bd_intf_net [get_bd_nets c8b10b_axi_s_axis_dec_ent] [get_bd_pins enlace_m_axis]

# Conecta los flujos entre las IP
connect_bd_intf_net [get_bd_nets c8b10b_axi_m_axis_cod] [get_bd_pins alineador_axi_s_axis]
connect_bd_intf_net [get_bd_nets alineador_axi_m_axis_dec] [get_bd_pins enlace_m_axis]

# Conecta las señales de salida a los puertos externos
make_bd_intf_pins_external -if { [get_bd_intf_nets c8b10b_axi_m_axis_cod] } -master [get_bd_intf_nets c8b10b_axi_m_axis_cod] -slave [get_bd_ports m_axis_cod]
make_bd_intf_pins_external -if { [get_bd_intf_nets alineador_axi_m_axis_dec] } -master [get_bd_intf_nets alineador_axi_m_axis_dec] -slave [get_bd_ports m_axis_dec]

# Conecta las señales de entrada a los puertos externos
make_bd_pins_external -if { [get_bd_pins enlace_sal[9:0]] } -master [get_bd_pins enlace_sal[9:0]] -slave [get_bd_ports sal]
make_bd_pins_external -if { [get_bd_pins alineador_axi_coma] } -master [get_bd_pins alineador_axi_coma] -slave [get_bd_ports coma]

# Conecta la IRQ del codificador a pl_ps_irq0
connect_bd_intf_net [get_bd_nets c8b10b_axi_irq] [get_bd_intf_nets ps_zynq_ultra_ps_e_pl_ps_irq0]

# Asigna las direcciones de memoria a cada IP en el mapa M_AXI_HPM0_FPD
assign_bd_address -target_names {[get_bd_cells c8b10b_axi]} -bus_type M_AXI [get_bd_intf_nets ps_zynq_ultra_ps_e_M00_AXI]

# Crea un Processor System Reset y una AXI SmartConnect con salida por IP hacia su s_axi
create_bd_cell -type ip -vlnv xilinx.com:ip:ps_reset_sync_rtl:2.0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.0

# Conecta los señales de reloj y reset a cada IP
connect_bd_intf_net [get_bd_nets c8b10b_axi_aclk] [get_bd_pins ps_zynq_ultra_ps_e_clk_wiz_0_clk_in1]
connect_bd_intf_net [get_bd_nets c8b10b_axi_aresetn] [get_bd_pins ps_zynq_ultra_ps_e_rst_clk_wiz_0_rst_in1]

# Valida el diseño sin errores
validate_bd_design

# Crea un M_AXI_HPM0_FPD de 32 bits y una pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_hp_m0_fpd:2.0
set_property -dict [list CONFIG.M00_DATA_WIDTH {32} CONFIG.M00_AWUSER_WIDTH {1}] [get_bd_cells axi_hp_m0_fpd_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:1.1

# Conecta los señales de reloj y reset a cada IP
connect_bd_intf_net [get_bd_nets ps_zynq_ultra_ps_e_M00_AXI] [get_bd_pins axi_hp_m0_fpd_0_M_AXI]
connect_bd_intf_net [get_bd_nets enlace_aclk] [get_bd_pins clk_wiz_0_clk_in1]

# Conecta las señales de reloj y reset a cada IP
connect_bd_intf_net [get_bd_nets c8b10b_axi_aclk] [get_bd_pins ps_zynq_ultra_ps_e_clk_wiz_0_clk_in1]
connect_bd_intf_net [get_bd_nets c8b10b_axi_aresetn] [get_bd_pins ps_zynq_ultra_ps_e_rst_clk_wiz_0_rst_in1]

# Valida el diseño sin errores
validate_bd_design

# Exporta el proyecto a un archivo xpr
export_project -file $project_dir/project.xpr -vivado_version Vivado 2024.2
