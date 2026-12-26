set_param general.maxThreads 4
set repo [lindex $argv 0]
set projDir [lindex $argv 1]
set linkFile [lindex $argv 2]

create_project -force kv260_proj ${projDir} -part xck26-sfvc784-2LV-c

# Read the IP cores
read_ip ${repo}/libro-fpga/ip/c8b10b_axi/1.0/c8b10b_axi.xci
read_ip ${repo}/libro-fpga/ip/alineador_axi/1.0/alineador_axi.xci
add_files -fileset sources_1 ${linkFile}

create_bd_design "kv260"

# Create and map AXI4-Stream interfaces
create_bd_cell -type module -reference c8b10b_axi "c8b10b_axi" -dir ./kv260
create_bd_cell -type module -reference alineador_axi "alineador_axi" -dir ./kv260

# Create and map the link module
create_bd_cell -type module -reference enlace "enlace" -dir ./kv260

# Set parameters for c8b10b_axi
set_property -dict [list CONFIG.aclk {pl_clk0}] [get_bd_cells c8b10b_axi]
set_property -dict [list CONFIG.s_axis_cod_ent_width {8} CONFIG.s_axis_cod_ent_tuser_width {1} CONFIG.m_axis_cod_width {16} CONFIG.m_axis_cod_tuser_width {1} CONFIG.s_axis_dec_ent_width {16} CONFIG.m_axis_dec_width {16} CONFIG.m_axis_dec_tuser_width {2}] [get_bd_cells c8b10b_axi]

# Set parameters for alineador_axi
set_property -dict [list CONFIG.aclk {pl_clk0}] [get_bd_cells alineador_axi]
set_property -dict [list CONFIG.s_axis_x_width {16} CONFIG.sal_width {9} CONFIG.coma {}] [get_bd_cells alineador_axi]

# Set parameters for enlace
set_property -dict [list CONFIG.aclk {pl_clk0}] [get_bd_cells enlace]
set_property -dict [list CONFIG.s_axis_width {16} CONFIG.s_axis_tuser_width {1} CONFIG.m_axis_al_width {16} CONFIG.sal {} CONFIG.coma {}] [get_bd_cells enlace]

# Connect interfaces
connect_bd_intf_net [get_bd_intf_pins c8b10b_axi/m_axis_cod] -boundary_type upper [get_bd_intf_pins enlace/s_axis]
connect_bd_intf_net [get_bd_intf_pins alineador_axi/s_axis_x] -boundary_type upper [get_bd_intf_pins enlace/m_axis_al]
connect_bd_intf_net [get_bd_intf_pins enlace/s_axis_dec_ent] -boundary_type upper [get_bd_intf_pins c8b10b_axi/s_axis_dec_ent]
connect_bd_net [get_bd_pins alineador_axi/sal[9:0]] -boundary_type upper [get_bd_pins enlace/sal]
connect_bd_net [get_bd_pins alineador_axi/coma] -boundary_type upper [get_bd_pins enlace/coma]

# Connect interrupt
connect_bd_net [get_bd_pins c8b10b_axi/irq] -boundary_type upper [create_bd_port -dir O pl_ps_irq0]

# Create Zynq Ultra PS with preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e "ps" -dir ./kv260
set_property -dict [list CONFIG.PRESET {KV260}] [get_bd_cells ps]
set_property -dict [list CONFIG.C_M_AXI_HPM0_FPD_DATA_WIDTH {32} CONFIG.C_M_AXI_HPM0_FPD_ADDR_WIDTH {14} CONFIG.C_M_AXI_HPM0_FPD_USER_WIDTH {1} CONFIG.C_PERIPHERAL_ARESETN_POLARITY {Active Low}] [get_bd_cells ps]

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect "smart_connect" -dir ./kv260
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {3}] [get_bd_cells smart_connect]
make_bd_intf_pins_external [get_bd_intf_pins ps/M_AXI_HPM0_FPD]

# Connect PS to SmartConnect and IP
connect_bd_intf_net [get_bd_intf_pins ps/s_axi] -boundary_type upper [get_bd_intf_pins smart_connect/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins c8b10b_axi/s_axi] -boundary_type upper [get_bd_intf_pins smart_connect/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins alineador_axi/s_axi] -boundary_type upper [get_bd_intf_pins smart_connect/M01_AXI]

# Connect IP to SmartConnect
connect_bd_intf_net [get_bd_intf_pins enlace/m_axis] -boundary_type upper [get_bd_intf_pins smart_connect/S01_AXI]

# Validate BD design and assign addresses
validate_bd_design

apply_bd_automation -rule xilinx.com:bd_autocode:processor -config {ip_version 2.5} -dir / -mode Auto [get_bd_cells ps]
make_bd_pins_external [get_bd_intf_pins c8b10b_axi/s_axis_cod_ent] [get_bd_pins enlace/m_axis]
make_bd_pins_external [get_bd_pins alineador_axi/sal[9:0]] [get_bd_pins enlace/sal]
make_bd_pins_external [get_bd_pins alineador_axi/coma] [get_bd_pins enlace/coma]

# Assign addresses and validate design
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode Slave [get_bd_addr_segs ps/M_AXI_HPM0_FPD/Reg]
assign_bd_address -offset 0x50000000 -range 0x10000000 -mode Slave [get_bd_addr_segs c8b10b_axi/S_AXI/Reg]
assign_bd_address -offset 0x60000000 -range 0x10000000 -mode Slave [get_bd_addr_segs alineador_axi/S_AXI/Reg]

validate_bd_design
