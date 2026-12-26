set_param general.maxThreads 4

# Argumentos de entrada
set ip_repo [lindex $argv 0]
set proj_dir [lindex $argv 1]
set link_file [lindex $argv 2]

# Crear el proyecto
create_project -force kv260_project ${proj_dir} -part xck26-sfvc784-2LV-c

# Agregar las IPs y el archivo de enlace
read_ip ${ip_repo}/libro-fpga/libro/c8b10b_axi/1.0.xci
read_ip ${ip_repo}/libro-fpga/libro/alineador_axi/1.0.xci
add_files -norecurse $link_file

# Crear el bloque de diseño
create_bd_design "design_1"

# Definir los pin names y la IP enlace
set aclk [create_bd_port -dir I -type clk aclk]
set aresetn [create_bd_port -dir I -type rst aresetn]
set s_axis_cod_ent [create_bd_port -dir I -width 8 -variant data s_axis_cod_ent]
set m_axis_cod [create_bd_port -dir O -width 16 -variant data m_axis_cod]
set s_axis_dec_ent [create_bd_port -dir I -width 16 -variant data s_axis_dec_ent]
set m_axis_dec [create_bd_port -dir O -width 16 -variant data m_axis_dec]
set irq [create_bd_port -dir O -type rst irq]

# Crear la IP enlace y conectar los flujos
create_bd_cell -type module -reference enlace -name enlace_0
connect_bd_net [get_ports aclk] [get_pins enlace_0/aclk]
connect_bd_net [get_ports aresetn] [get_pins enlace_0/aresetn]
connect_bd_intf_net [get_bd_intf_pins enlace_0/s_axis_cod_ent] [get_bd_intf_pins c8b10b_axi_0/s_axis_cod_ent]
connect_bd_intf_net [get_bd_intf_pins enlace_0/m_axis_al] [get_bd_intf_pins alineador_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins enlace_0/s_axis_dec_ent] [get_bd_intf_pins c8b10b_axi_0/s_axis_dec_ent]
connect_bd_intf_net [get_bd_intf_pins enlace_0/m_axis] [get_bd_intf_pins alineador_axi_0/m_axis_dec]

# Conectar los flujos de la IP alineador
set sal [create_bd_port -dir O -width 10 -variant data sal]
set coma [create_bd_port -dir O -type rst coma]
connect_bd_net [get_ports aclk] [get_pins alineador_axi_0/aclk]
connect_bd_net [get_ports aresetn] [get_pins alineador_axi_0/aresetn]
connect_bd_intf_net [get_bd_intf_pins enlace_0/sal[9:0]] [get_bd_intf_pins alineador_axi_0/sal[9:0]]
connect_bd_net [get_pins alineador_axi_0/coma] [get_ports coma]

# Conectar la interrupción
connect_bd_net [get_pins c8b10b_axi_0/irq] [get_ports irq]

# Crear el Processor System y conectarlo a las IPs
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property PCIE_Bus_Type Auto [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_templating:processor:1.0 -config {has_debug false has_emac none has_enet0 none has_enet1 none has_qspi none} [get_bd_cells zynq_ultra_ps_e_0]
set_property M_AXI_HPM0_FPD_0.clk_freq 100000000 [get_bd_cells zynq_ultra_ps_e_0]
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 ps_m_axi
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_ports ps_m_axi]

# Conectar las IPs a M_AXI_HPM0_FPD
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode Slave [get_bd_addr_segs {c8b10b_axi_0/M_AXI}]
assign_bd_address -offset 0x50000000 -range 0x10000000 -mode Slave [get_bd_addr_segs {alineador_axi_0/M_AXI}]

# Crear los puertos externos
make_bd_intf_pins_external [get_bd_intf_ports ps_m_axi]
make_bd_pins_external [get_bd_ports aclk aresetn s_axis_cod_ent m_axis_cod s_axis_dec_ent m_axis_dec sal coma irq]

# Validar el diseño
validate_bd_design

# Guardar el diseño
save_bd_design
