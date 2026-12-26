set_param general.maxThreads 4

# Cargar repositorio y carpeta del proyecto
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Crear un nuevo proyecto en Vivado
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force -objects {project_single}

# Seleccionar la placa y el preset de automatización
set_property platform.xilinx.com:kv260_som:part0:1.4 [current_project]
apply_bd_automation -target {system_mmdc_0} -flow {Partreconstruct} -interface {auto_connector}

# Agregar IP al proyecto
add_files -norecurse -fileset [get_filesets sources_1] \
  [glob -nocomplain -directory $repo/libro-fpga/libro/ mod_qpsk_axi.v]

add_files -norecurse -fileset [get_filesets sources_1] \
  [glob -nocomplain -directory $repo/libro-fpga/libro/ demod_qpsk_axi.v]

# Agregar bloques al diseño
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 zynq_ultra_ps_e_0

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0

create_bd_cell -type ip -vlnv xilinx.com:ip:m_axi_hp:2.0 m_axi_hpm0_fpd_0

# Conectar los bloques
make_bd_intf_pins_external -of {zynq_ultra_ps_e_0/proc_sys_reset_0/M_AXI_HPM0_FPD} \
  -mode Slave -instance_name M_AXI_HPM0_FPD

make_bd_intf_pins_external -of {axi_smartconnect_0/s_axi} \
  -mode Slave -instance_name s_axi

# Conectar los flujos de datos
connect_bd_intf_net -net mod_qpsk_axi_0/m_axis_iq [get_bd_pins axi_smartconnect_0/s_axis_iq]

connect_bd_intf_net -net demod_qpsk_axi_0/s_axis_iq [get_bd_pins axi_smartconnect_0/m_axis_iq]

# Conectar los relojes y reset
connect_bd_intf_net -net zynq_ultra_ps_e_0/pl_clk0 [get_bd_pins m_axi_hpm0_fpd_0/aclk]
connect_bd_intf_net -net demod_qpsk_axi_0/aresetn [get_bd_pins axi_smartconnect_0/peripheral_aresetn]

# Conectar los conduits
make_bd_pins_external -of {m_axi_hpm0_fpd_0/aclk} \
  -mode Slave -instance_name aclk

make_bd_pins_external -of {demod_qpsk_axi_0/aresetn} \
  -mode Slave -instance_name arersetn

# Asignar direcciones a las IP
assign_bd_address -interface m_axi -addr_range 0x00000000 0xFFFFFFFF [get_bd_cells mod_qpsk_axi_0]
assign_bd_address -interface m_axi -addr_range 0x00001000 0x00001FFF [get_bd_cells demod_qpsk_axi_0]

# Validar el diseño
validate_bd_design

# Exportar el diseño a un archivo HDL
write_bd_tcl -force kv260_design.tcl
