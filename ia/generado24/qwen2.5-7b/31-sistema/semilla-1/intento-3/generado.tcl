set_param general.maxThreads 4

# Define paths
set repoPath [lindex $argv 0]
set projPath [lindex $argv 1]

# Create project
create_project -force kv260_som ${projPath} -part xck26-sfvc784-2LV-c

# Check if the IP files exist before reading them
if {[file exists "${repoPath}/libro-fpga/axi/pdm_pcm_axi.xci"]} {
    read_ip ${repoPath}/libro-fpga/axi/pdm_pcm_axi.xci
} else {
    puts "Error: File or Directory '${repoPath}/libro-fpga/axi/pdm_pcm_axi.xci' does not exist."
    exit 1
}

if {[file exists "${repoPath}/libro-fpga/axi/fir_axi.xci"]} {
    read_ip ${repoPath}/libro-fpga/axi/fir_axi.xci
} else {
    puts "Error: File or Directory '${repoPath}/libro-fpga/axi/fir_axi.xci' does not exist."
    exit 1
}

if {[file exists "${repoPath}/libro-fpga/axi/eco_axi.xci"]} {
    read_ip ${repoPath}/libro-fpga/axi/eco_axi.xci
} else {
    puts "Error: File or Directory '${repoPath}/libro-fpga/axi/eco_axi.xci' does not exist."
    exit 1
}

if {[file exists "${repoPath}/libro-fpga/axi/sonometro_axi.xci"]} {
    read_ip ${repoPath}/libro-fpga/axi/sonometro_axi.xci
} else {
    puts "Error: File or Directory '${repoPath}/libro-fpga/axi/sonometro_axi.xci' does not exist."
    exit 1
}

# Get IP instances
set pdm_pcm_axi [get_ips pdm_pcm_axi]
set fir_axi [get_ips fir_axi]
set eco_axi [get_ips eco_axi]
set sonometro_axi [get_ips sonometro_axi]

# Create and connect the design
create_bd_design "kv260_som"

# Create and connect interfaces
make_bd_intf_pins_external [get_bd_intf_nets m_axis_y_pdm_pcm_axi]
make_bd_intf_pins_external [get_bd_intf_nets s_axis_x_fir_axi]
make_bd_intf_pins_external [get_bd_intf_nets s_axis_x_eco_axi]
make_bd_intf_pins_external [get_bd_intf_nets s_axis_x_sonometro_axi]
make_bd_intf_pins_external [get_bd_intf_nets m_axis_y_fir_axi]
make_bd_intf_pins_external [get_bd_intf_nets m_axis_y_eco_axi]
make_bd_intf_pins_external [get_bd_intf_nets m_axis_nivel_sonometro_axi]

# Connect the AXI interfaces
connect_bd_intf_net -intf_net m_axis_y_pdm_pcm_axi [get_bd_intf_pins pdm_pcm_axi/m_axis_y] [get_bd_intf_pins fir_axi/s_axis_x]
connect_bd_intf_net -intf_net s_axis_x_fir_axi [get_bd_intf_pins fir_axi/s_axis_x] [get_bd_intf_pins eco_axi/s_axis_x]
connect_bd_intf_net -intf_net s_axis_x_eco_axi [get_bd_intf_pins eco_axi/s_axis_x] [get_bd_intf_pins sonometro_axi/s_axis_x]
connect_bd_intf_net -intf_net m_axis_y_eco_axi [get_bd_intf_pins eco_axi/m_axis_y] [get_bd_intf_pins sonometro_axi/s_axis_x]

# Create and connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_irq
add_bd_port -dir O -from 1 -to 0 pl_ps_irq0
make_bd_pins_external [get_bd_ports pl_ps_irq0]
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat_irq]
connect_bd_intf_net -intf_net s00_axi_irq [get_bd_intf_pins pdm_pcm_axi/s_axi] [get_bd_intf_pins xlconcat_irq/In0]
connect_bd_intf_net -intf_net s01_axi_irq [get_bd_intf_pins sonometro_axi/s_axi] [get_bd_intf_pins xlconcat_irq/In1]

# Create and connect clock and reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset
set_property -dict [list CONFIG.C_AUX_RST_WIDTH {0} CONFIG.C_EXT_RESET_HIGH {0}] [get_bd_cells proc_sys_reset]
make_bd_pins_external [get_bd_pins proc_sys_reset/peripheral_aresetn]
connect_bd_net -net sys_rst_0 [get_bd_pins proc_sys_reset/peripheral_aresetn] [get_bd_pins pdm_pcm_axi/aresetn]
connect_bd_net -net sys_rst_0 [get_bd_pins proc_sys_reset/peripheral_aresetn] [get_bd_pins fir_axi/aresetn]
connect_bd_net -net sys_rst_0 [get_bd_pins proc_sys_reset/peripheral_aresetn] [get_bd_pins eco_axi/aresetn]
connect_bd_net -net sys_rst_0 [get_bd_pins proc_sys_reset/peripheral_aresetn] [get_bd_pins sonometro_axi/aresetn]

# Create and connect clock
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz clk_wiz
set_property -dict [list CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {100.000} CONFIG.PRIM_SOURCE {DPLLL} CONFIG.PRIM_IN_FREQ {250.000}] [get_bd_cells clk_wiz]
make_bd_pins_external [get_bd_intf_pins clk_wiz/clk_out1]
connect_bd_net -net pl_clk0 [get_bd_pins clk_wiz/clk_out1]

# Create and connect AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect axi_sc
set_property -dict [list CONFIG.NUM_MI {4} CONFIG.NUM_SI {0}] [get_bd_cells axi_sc]
make_bd_pins_external [get_bd_intf_pins axi_sc/M00_AXI]
make_bd_pins_external [get_bd_intf_pins axi_sc/M01_AXI]
make_bd_pins_external [get_bd_intf_pins axi_sc/M02_AXI]
make_bd_pins_external [get_bd_intf_pins axi_sc/M03_AXI]

# Connect M_AXI_HPM0_FPD
assign_bd_address -offset 0x40000000 -range 419430400 -mode Slave [get_bd_addr_segs {axi_sc/M00_AXI }]
assign_bd_address -offset 0x80000000 -range 419430400 -mode Slave [get_bd_addr_segs {axi_sc/M01_AXI }]
assign_bd_address -offset 0xC0000000 -range 419430400 -mode Slave [get_bd_addr_segs {axi_sc/M02_AXI }]
assign_bd_address -offset 0x10000000 -range 419430400 -mode Slave [get_bd_addr_segs {axi_sc/M03_AXI }]

# Connect clocks and resets
connect_bd_net -net pl_clk0 [get_bd_pins pdm_pcm_axi/aclk]
connect_bd_net -net pl_clk0 [get_bd_pins fir_axi/aclk]
connect_bd_net -net pl_clk0 [get_bd_pins eco_axi/aclk]
connect_bd_net -net pl_clk0 [get_bd_pins sonometro_axi/aclk]
connect_bd_net -net pl_clk0 [get_bd_pins clk_wiz/CLK_IN1]

# Validate design
validate_bd_design

puts "Design created and validated successfully."
