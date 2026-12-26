# Configurar parámetros generales
set_param general.maxThreads 4

# Abrir el proyecto
open_project -create_project [lindex $argv 1]

# Agregar las IP al diseño
add_files -cflags "-ip_repo [lindex $argv 0]" \
    libro-fpga:libro:pdm_pcm_axi:1.0 \
    libro-fpga:libro:fir_axi:1.0 \
    libro-fpga:libro:eco_axi:1.0 \
    libro-fpga:libro:sonometro_axi:1.0

# Agregar el PS zynq_ultra_ps_e
add_files -cflags "-ip_repo xilinx.com:platform:kv260_som:part0:1.4" \
    zynq_ultra_ps_e:zynq_ultra_ps_e:1.3

# Crear la instancia del PS
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:1.3 zynq_ultra_ps_e_0

# Configurar el PS con el preset de la placa
apply_bd_automation -interface aclk -instance zynq_ultra_ps_e_0 -widget _tlstr_0 [get_bd_cells zynq_ultra_ps_e_0]

# Agregar M_AXI_HPM0_FPD y pl_clk0
add_bd_intf_pins -if { [get_bd_intf_pins M_AXI_HPM0_FPD] } -type AXI4 -mode Master -width 32 -name M_AXI_HPM0_FPD
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.FREQ_HZ {100000000}] [get_bd_intf_pins M_AXI_HPM0_FPD]

# Agregar el Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.1 proc_sys_reset_0

# Agregar el AXI SmartConnect
add_bd_intf_pins -if { [get_bd_intf_pins S_AXI] } -type AXI4 -mode Slave -width 32 -name S_AXI
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0

# Conectar las IP al PS
connect_bd_intf_net [get_bd_intf_pins M_AXI_HPM0_FPD] [get_bd_intf_pins zynq_ultra_ps_e_0:M_AXI_HPM0_FPD]
connect_bd_intf_net [get_bd_intf_pins S_AXI] [get_bd_intf_pins axi_smartconnect_0:S_AXI]

# Conectar las IP entre sí
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi:m_axis_y] [get_bd_intf_pins fir_axi:s_axis_x]
connect_bd_intf_net [get_bd_intf_pins fir_axi:m_axis_y] [get_bd_intf_pins eco_axi:s_axis_x]
connect_bd_intf_net [get_bd_intf_pins eco_axi:m_axis_y] [get_bd_intf_pins sonometro_axi:s_axis_x]

# Conectar las interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi:irq] [get_bd_intf_pins xlconcat_0:I]
connect_bd_intf_net [get_bd_intf_pins sonometro_axi:irq] [get_bd_intf_pins xlconcat_0:I]
set_property -dict [list CONFIG.Input_ports {2}] [get_bd_cells xlconcat_0]

# Conectar los conduits
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:2.1 xlconstant_0
connect_bd_intf_net [get_bd_pins pdm_clk] [get_bd_pins xlconstant_0:DIN]
set_property -dict [list CONFIG.Output_ports {1}] [get_bd_cells xlconstant_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:2.1 xlconstant_1
connect_bd_intf_net [get_bd_pins pdm_dat] [get_bd_pins xlconstant_1:DIN]
set_property -dict [list CONFIG.Output_ports {1}] [get_bd_cells xlconstant_1]

# Conectar los puertos externos
make_bd_intf_pins_external [get_bd_intf_pins m_axis_y]
make_bd_intf_pins_external [get_bd_intf_pins s_axis_x]
make_bd_pins_external [get_bd_pins pdm_clk]
make_bd_pins_external [get_bd_pins pdm_dat]

# Asignar direcciones a las IP
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x40000000 [get_bd_cells pdm_pcm_axi]
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x42000000 [get_bd_cells fir_axi]
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x44000000 [get_bd_cells eco_axi]
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x46000000 [get_bd_cells sonometro_axi]

# Validar el diseño
validate_bd_design

# Exportar el proyecto
export_project -file [lindex $argv 1].xpr -force
