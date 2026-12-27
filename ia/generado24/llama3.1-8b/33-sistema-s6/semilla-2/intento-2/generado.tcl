set_param general.maxThreads 4

# Cargar repositorio y carpeta del proyecto
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Crear un nuevo proyecto en Vivado
create_project -name KV260_Design -part xck26-sfvc784-2LV-c -force

# Seleccionar la placa y el preset de configuración
apply_bd_automation -interface clk_wiz_0_clk_out -filter IP:clk_wiz:clk_wiz.0 -instance ip_0 -utils "add_bd_input -dv 24M -name pclk"
apply_bd_automation -interface rst_psu_1_reset_in -filter IP:rst_psu:rst_psu.1 -instance ip_1

# Crear el sistema de PS y Zynq UltraPS
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:9.2 zynq_ultra_ps_e_0
apply_bd_automation -interface M_AXI_HPM0_FPD -filter IP:m_axi_hp:axi_hp.0 -instance m_axi_hpm0_fpd

# Crear el AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_smartconnect:2.1 axis_smartconnect_0

# Crear las instancias de IP
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:captura_dvp_axi:1.0 captura_dvp_axi_0
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:ecualizacion_axi:1.0 ecualizacion_axi_0
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:convolucion_axi:1.0 convolucion_axi_0
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_0
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_1
create_bd_cell -type ip -vlnv $repo:$project_dir:libro-fpga:libro:centroide_axi:1.0 centroide_axi_0

# Conectar los flujos de datos entre las IP
connect_bd_intf_net -net m_axis_y_captura_dvp_axi_0_m_axis [get_bd_pins captura_dvp_axi_0/m_axis_y] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]
connect_bd_intf_net -net s_axis_ecualizacion_axi_0_s_axis [get_bd_intf_pins ecualizacion_axi_0/s_axis_x] [get_bd_intf_pins axis_data_fifo_1/S_AXIS]
connect_bd_intf_net -net m_axis_y_ecualizacion_axi_0_m_axis [get_bd_intf_pins ecualizacion_axi_0/m_axis_y] [get_bd_intf_pins convolucion_axi_0/s_axis_x]
connect_bd_intf_net -net m_axis_y_convolucion_axi_0_m_axis [get_bd_intf_pins convolucion_axi_0/m_axis_y] [get_bd_intf_pins morfologia_axi_0/s_axis_x]
connect_bd_intf_net -net m_axis_y_morfologia_axi_0_m_axis [get_bd_intf_pins morfologia_axi_0/m_axis_y] [get_bd_intf_pins morfologia_axi_1/s_axis_x]
connect_bd_intf_net -net m_axis_y_morfologia_axi_1_m_axis [get_bd_intf_pins morfologia_axi_1/m_axis_y] [get_bd_intf_pins centroide_axi_0/s_axis_x]

# Conectar las interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_0
connect_bd_intf_net -net irq_ecualizacion_axi_0_irq [get_bd_intf_pins ecualizacion_axi_0/irq] [get_bd_intf_pins xlconcat_0/I]
connect_bd_intf_net -net irq_centroide_axi_0_irq [get_bd_intf_pins centroide_axi_0/irq] [get_bd_intf_pins xlconcat_0/I1]

# Conectar los puertos de reloj y reset
set_property -dict [list CONFIG.PCLK_PIN pclk PCLK_FREQ_HZ 24000000.0] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -net pl_clk0_pl_clk0 [get_bd_intf_pins convolucion_axi_0/m_axis_aclk] [get_bd_intf_pins morfologia_axi_0/m_axis_aclk]
connect_bd_intf_net -net pl_clk0_pl_clk0 [get_bd_intf_pins morfologia_axi_1/m_axis_aclk] [get_bd_intf_pins centroide_axi_0/m_axis_aclk]

# Conectar los puertos de reset
set_property -dict [list CONFIG.RESET_PIN peripheral_resetn PERIPHERAL_RESETN_FREQ_HZ 24000000.0] [get_bd_intf_pins zynq_ultra_ps_e_0/peripheral_aresetn]
connect_bd_intf_net -net peripheral_resetn_peripheral_resetn [get_bd_intf_pins captura_dvp_axi_0/aresetn] [get_bd_intf_pins ecualizacion_axi_0/aresetn]
connect_bd_intf_net -net peripheral_resetn_peripheral_resetn [get_bd_intf_pins convolucion_axi_0/aresetn] [get_bd_intf_pins morfologia_axi_0/aresetn]
connect_bd_intf_net -net peripheral_resetn_peripheral_resetn [get_bd_intf_pins morfologia_axi_1/aresetn] [get_bd_intf_pins centroide_axi_0/aresetn]

# Conectar los puertos de salida
make_bd_intf_pins_external -interface m_axis_y_captura_dvp_axi_0_m_axis [get_bd_intf_pins captura_dvp_axi_0/m_axis_y]
make_bd_intf_pins_external -interface s_axis_ecualizacion_axi_0_s_axis [get_bd_intf_pins ecualizacion_axi_0/s_axis_x]
make_bd_intf_pins_external -interface m_axis_y_convolucion_axi_0_m_axis [get_bd_intf_pins convolucion_axi_0/m_axis_y]
make_bd_intf_pins_external -interface s_axis_morfologia_axi_0_s_axis [get_bd_intf_pins morfologia_axi_0/s_axis_x]
make_bd_intf_pins_external -interface m_axis_y_morfologia_axi_1_m_axis [get_bd_intf_pins morfologia_axi_1/m_axis_y]

# Conectar los conduits
make_bd_pins_external -name vsync [get_bd_pins captura_dvp_axi_0/vsync]
make_bd_pins_external -name href [get_bd_pins captura_dvp_axi_0/href]
make_bd_pins_external -name d7 [get_bd_pins captura_dvp_axi_0/d7]

# Asignar direcciones a cada IP
assign_bd_address -interface m_axi_hpm0_fpd -offset 0x00000000 -range 0x10000000 zynq_ultra_ps_e_0/M_AXI_HPM0_FPD

# Validar el diseño
validate_bd_design

# Exportar el diseño a un archivo HDL
export_design -action write_hdl -dir $project_dir/designs/KV260_Design
