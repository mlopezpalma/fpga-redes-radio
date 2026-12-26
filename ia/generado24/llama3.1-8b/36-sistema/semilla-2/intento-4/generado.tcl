set_param general.maxThreads 4

# Crear proyecto
create_project -name libro_fpga -part xck26-sfvc784-2LV-c -force

# Agregar IP del repositorio
add_files -norecurse [glob -nocomplain $argv0/libro-fpga/libro/c8b10b_axi/*.v]

# Agregar alineador AXI
add_files -norecurse [glob -nocomplain $argv0/libro-fpga/libro/alineador_axi/*.v]

# Agregar enlace de Verilog
add_files -norecurse $argv2

# Crear bloque de diseño
create_bd_design -name libro_fpga -part xck26-sfvc784-2LV-c

# Crear PS Zynq UltraPS
apply_bd_automation -flow create_openocd -interface ps7_clocks -name auto_rst_ps7 -language 0 -step "timescale" -files [list]
apply_bd_automation -flow create_openocd -interface ps7_clocks -name auto_rst_ps7 -language 1 -step "create_clock" -files [list]
apply_bd_automation -flow create_openocd -interface ps7_clocks -name auto_rst_ps7 -language 2 -step "apply_clock" -files [list]

# Crear AXI SmartConnect
apply_bd_automation -flow create_openocd -interface axi_smartconnect -name auto_pl_ps_axi -language 0 -step "timescale" -files [list]
apply_bd_automation -flow create_openocd -interface axi_smartconnect -name auto_pl_ps_axi -language 1 -step "create_port" -files [list]
apply_bd_automation -flow create_openocd -interface axi_smartconnect -name auto_pl_ps_axi -language 2 -step "apply_port" -files [list]

# Crear M_AXI_HPM0_FPD
create_bd_intf_ip -name M_AXI_HPM0_FPD -type hpm0_fpd

# Agregar IP al módulo de interconexión
add_bd_intf_pins_external -intf_name M_AXI_HPM0_FPD -clock pl_clk0 -freq 100000000 -reset peripheral_aresetn
make_bd_intf_pins_external -intf_name M_AXI_HPM0_FPD

# Crear puertos externos para flujos de datos
add_bd_pins_external -pin_name sal[9:0] -direction input -clock pl_clk0 -freq 100000000
add_bd_pins_external -pin_name coma -direction input -clock pl_clk0 -freq 100000000

# Conectar IP al módulo de interconexión
create_bd_cell -type module -reference c8b10b_axi_1
create_bd_cell -type module -reference alineador_axi_1
create_bd_cell -type module -reference enlace_1

connect_bd_intf_net [get_bd_pins external_sal[9:0]] [get_bd_intf_pins c8b10b_axi_1_s_axis_cod_ent[7:0]]
connect_bd_intf_net [get_bd_intf_pins c8b10b_axi_1_m_axis_cod[15:0]] [get_bd_intf_pins enlace_1_s_axis[15:0]]
connect_bd_intf_net [get_bd_intf_pins alineador_axi_1_m_axis_al[15:0]] [get_bd_intf_pins enlace_1_s_axis_x[15:0]]
connect_bd_intf_net [get_bd_intf_pins enlace_1_m_axis[15:0]] [get_bd_intf_pins c8b10b_axi_1_s_axis_dec_ent[15:0]]

# Conectar flujos de datos entre IP
connect_bd_intf_net [get_bd_intf_pins c8b10b_axi_1_m_axis_cod[15:0]] [get_bd_intf_pins external_coma]
connect_bd_intf_net [get_bd_intf_pins alineador_axi_1_m_axis_al[15:0]] [get_bd_intf_pins external_sal[9:0]]
connect_bd_intf_net [get_bd_intf_pins enlace_1_m_axis[15:0]] [get_bd_intf_pins external_coma]

# Conectar interrupciones
connect_bd_intf_net [get_bd_intf_pins c8b10b_axi_1_irq] [get_bd_intf_pins pl_ps_irq0]

# Asignar direcciones a IP en el módulo de interconexión
assign_bd_address -intf_name M_AXI_HPM0_FPD -ip 0 -base_addr 0x00000000 -region Ramba

# Validar diseño sin errores
validate_bd_design -design libro_fpga

# Verificar que cada IP esté en el mapa de interconexión
get_property -name INTERCONNECT [get_bd_intf_pins M_AXI_HPM0_FPD]
foreach ip [get_bd_cells] {
  if { $ip == "c8b10b_axi_1" || $ip == "alineador_axi_1" || $ip == "enlace_1" } {
    set_property -name INTERCONNECT -value 1 -object [get_bd_intf_pins M_AXI_HPM0_FPD]
  }
}

# Exportar diseño
export_design -action write_bitstream
