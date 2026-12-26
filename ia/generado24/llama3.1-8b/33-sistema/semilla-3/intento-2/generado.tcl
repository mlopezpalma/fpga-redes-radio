set_param general.maxThreads 4

# Cargar repositorio de IP
read_ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0/captura_dvp_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/mediana_axi/1.0/mediana_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/sobel_axi/1.0/sobel_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0/centroide_axi.xci

# Cargar proyecto
current_project -n [lindex $argv 1]

# Crear diseño de bloques
create_bd_design -name design_1

# Agregar PS y configurarlo según la placa
apply_bd_automation -interface ps7_reset_s0 -filter IP -instance zynq_ultra_ps_e_0 -func user_set_hwm_mult {2} -widget ps7_reset_s0_rst
apply_bd_automation -interface ps7_clk0 -filter IP -instance zynq_ultra_ps_e_0 -func user_set_hwm_mult {2} -widget ps7_clk0_clk

# Agregar M_AXI_HPM0_FPD y configurarlo según la placa
create_bd_intf -name M_AXI_HPM0_FPD -type axi4 -where {0 nx 1} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -interface M_AXI_HPM0_FPD -filter IP -instance m_axi_hpm0_fpd_0 -func user_set_hwm_mult {32}

# Agregar AXI SmartConnect
create_bd_intf -name S_AXI -type axi4 -where {0 nx 1} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -interface S_AXI -filter IP -instance axi_smartconnect_0 -func user_set_hwm_mult {32}

# Agregar Processor System Reset
apply_bd_automation -interface ps7_reset_s0 -filter IP -instance processor_system_reset_0 -func user_set_hwm_mult {2} -widget ps7_reset_s0_rst

# Agregar axis_data_fifo y configurarlo según la placa
create_bd_intf -name S_AXIS -type axi4_stream -where {0 nx 1} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -interface S_AXIS -filter IP -instance axis_data_fifo_0 -func user_set_hwm_mult {16}

# Conectar IP y flujos
connect_bd_intf_net -intf_net s_axis_y [get_bd_intf_pins capture_dvp_axi_0/s_axis_y]
connect_bd_intf_net -intf_net m_axis_x [get_bd_intf_pins mediana_axi_0/m_axis_x]
connect_bd_intf_net -intf_net m_axis_y [get_bd_intf_pins sobel_axi_0/m_axis_y]
connect_bd_intf_net -intf_net s_axis_x [get_bd_intf_pins centroide_axi_0/s_axis_x]

# Conectar interrupciones
connect_bd_intf_net -intf_net irq [get_bd_intf_pins centroide_axi_0/irq] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Hacer puertos externos y asignar direcciones de memoria
make_bd_intf_pins_external -intf_net s_axis_y [get_bd_intf_pins capture_dvp_axi_0/s_axis_y]
make_bd_intf_pins_external -intf_net m_axis_x [get_bd_intf_pins mediana_axi_0/m_axis_x]
make_bd_intf_pins_external -intf_net m_axis_y [get_bd_intf_pins sobel_axi_0/m_axis_y]
make_bd_intf_pins_external -intf_net s_axis_x [get_bd_intf_pins centroide_axi_0/s_axis_x]

assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x40000000 capture_dvp_axi_0
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x80000000 mediana_axi_0
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0xc0000000 sobel_axi_0
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x100000000 centroide_axi_0

# Validar diseño
validate_bd_design
