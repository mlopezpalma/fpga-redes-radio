set_param general.maxThreads 4
open_project [lindex $argv 1]
create_bd_design "kv260_system"
set_repo_path [lindex $argv 0]

# Add IP cores
create_ip -name c8b10b_axi -version 1.0 -vendor libro-fpga.vivadoip -library libro -module_name codificador
create_ip -name alineador_axi -version 1.0 -vendor libro-fpga.vivadoip -library libro -module_name alineador

# Set properties for IPs
set_property -dict [list CONFIG.aclk {pl_clk0}] [get_ips codificador]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.s_axis_cod_ent_width {8} CONFIG.m_axis_cod_width {16} CONFIG.s_axis_cod_ent_tuser_width {1} CONFIG.m_axis_cod_tuser_width {1}] [get_ips codificador]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.s_axis_dec_ent_width {16} CONFIG.m_axis_dec_width {16} CONFIG.m_axis_dec_tuser_width {2}] [get_ips alineador]

# Add Verilog module for linking
add_files [lindex $argv 2]
create_bd_cell -type module -reference enlace

# Set parameters for the link module
set_property DESFASE 3 [get_bd_cells enlace]

# Connect signals between IPs and link module
connect_bd_net aclk [get_bd_pins codificador/aclk] [get_bd_pins alineador/aclk]
connect_bd_net aresetn [get_bd_pins codificador/aresetn] [get_bd_pins alineador/aresetn]
connect_bd_intf_net -intf_net s_axis_cod_ent [get_bd_intf_pins codificador/s_axis_cod_ent] [get_bd_intf_pins enlace/s_axis]
connect_bd_intf_net -intf_net m_axis_cod [get_bd_intf_pins codificador/m_axis_cod] [get_bd_intf_pins enlace/m_axis_cod]
connect_bd_intf_net -intf_net s_axis_al [get_bd_intf_pins alineador/s_axis_x] [get_bd_intf_pins enlace/s_axis_al]
connect_bd_intf_net -intf_net m_axis_dec_ent [get_bd_intf_pins codificador/s_axis_dec_ent] [get_bd_intf_pins enlace/m_axis_dec_ent]
connect_bd_intf_net -intf_net m_axis_dec [get_bd_intf_pins alineador/s_axis_x] [get_bd_intf_pins enlace/m_axis_dec]
connect_bd_net s_axis_al [get_bd_pins enlace/s_axis_al] [get_bd_pins alineador/s_axis_x]
connect_bd_net m_axis_dec_ent [get_bd_pins enlace/m_axis_dec_ent] [get_bd_pins codificador/s_axis_dec_ent]
connect_bd_net m_axis_dec [get_bd_pins enlace/m_axis_dec] [get_bd_pins alineador/s_axis_x]
connect_bd_net sal [get_bd_pins alineador/sal] [get_bd_pins enlace/sal]
connect_bd_net coma [get_bd_pins alineador/coma] [get_bd_pins enlace/coma]
connect_bd_net irq [get_bd_pins codificador/irq] [get_port pl_ps_irq0]

# Zynq Ultra PS E
create_ip -name zynq_ultra_ps_e -version 3.4 -vendor xilinx.com -library ip -module_name zynq_ultra_ps_e
set_property -dict [list CONFIG.PSU_VERSION STRING "1.4" CONFIG.PSU_TYPE {kv260_som} CONFIG.C_USE_S_AXI_HPM {1}] [get_ips zynq_ultra_ps_e]
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {m00_reset_name processor_sys_m00_reset m00_axi {M_AXI_HPM0_FPD} m00_axi_address {32}} [get_bd_cells zynq_ultra_ps_e]

# Connect M_AXI_HPM0_FPD to IPs
assign_bd_address -address_block_name axi_block [get_bd_addr_segs [get_bd_intf_pins codificador/M_AXI] -range 32]
assign_bd_address -address_block_name axi_block [get_bd_addr_segs [get_bd_intf_pins alineador/M_AXI] -range 32]

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 interconecta
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] [get_bd_cells interconecta]
connect_bd_intf_net -intf_net s_axi [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins interconecta/S00_AXI]
connect_bd_intf_net -intf_net m_axis_al [get_bd_intf_pins enlace/m_axis_al] [get_bd_intf_pins interconecta/M00_AXIS]

# External interfaces
make_bd_intf_pins_external [get_bd_intf_pins codificador/M_AXI]
make_bd_intf_pins_external [get_bd_intf_pins alineador/M_AXI]
make_bd_pins_external [get_bd_pins enlace/sal]
make_bd_pins_external [get_bd_pins enlace/coma]

# Validate design
validate_bd_design

# Save the project with a valid .xpr extension
save_project [lindex $argv 1].xpr

close_project
