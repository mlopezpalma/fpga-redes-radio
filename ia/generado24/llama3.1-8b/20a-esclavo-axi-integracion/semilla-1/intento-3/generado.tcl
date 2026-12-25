# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Define the IP repository directory (reemplaza con la ruta real del directorio)
set ip_dir "/path/to/ip_dir"

# Add the IP repository directory
add_files -norecurse [file normalize "${ip_dir}/libro-fpga/libro/mem_axi4_axi"]

# Create the Zynq Ultra PS E block with apply board preset
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.5 {zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} \
                     CONFIG.PS_S_AXI_ACLK {pl_clk0} \
                     CONFIG.PS_S_AXI_ARESETN {ps7_reset_s} \
                     CONFIG.PS_S_AXI_ENABLE_S_AXI {1}] $zynq_ultra_ps_e_0

# Create the M_AXI_HPM0_FPD block
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_hp:2.0 {M_AXI_HPM0_FPD_0}
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} \
                     CONFIG.AXI_ADDR_WIDTH {32}] $M_AXI_HPM0_FPD_0

# Create the AXI SmartConnect block
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:1.1 {AXI_SMARTCONNECT_0}
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} \
                     CONFIG.AXI_ADDR_WIDTH {32}] $AXI_SMARTCONNECT_0

# Create the AXI DMA block
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 {AXI_DMA_0}
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {32} \
                     CONFIG.S2MM_DATA_WIDTH {32}] $AXI_DMA_0

# Create the memory block
create_bd_cell -type ip -vlnv libro-fpga:libro:mem_axi4_axi:1.0 {MEM_AXI4_AXI_0}
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} \
                     CONFIG.AXI_ADDR_WIDTH {32}] $MEM_AXI4_AXI_0

# Create the S_AXI_HP0_FPD block
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_hp:2.0 {S_AXI_HP0_FPD_0}
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} \
                     CONFIG.AXI_ADDR_WIDTH {32}] $S_AXI_HP0_FPD_0

# Connect the blocks
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins MEM_AXI4_AXI_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/ps7_reset_s] [get_bd_pins MEM_AXI4_AXI_0/aresetn]
connect_bd_net [get_bd_pins M_AXI_HPM0_FPD_0/m_axi_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins AXI_SMARTCONNECT_0/s_axi_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins MEM_AXI4_AXI_0/s_axi_awaddr] [get_bd_pins AXI_SMARTCONNECT_0/m_axi_awaddr]
connect_bd_net [get_bd_pins MEM_AXI4_AXI_0/s_axi_wdata] [get_bd_pins AXI_SMARTCONNECT_0/m_axi_wdata]
connect_bd_net [get_bd_pins S_AXI_HP0_FPD_0/s_axi_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins MEM_AXI4_AXI_0/s_axi_araddr] [get_bd_pins AXI_SMARTCONNECT_0/m_axi_araddr]
connect_bd_net [get_bd_pins MEM_AXI4_AXI_0/s_axi_rdata] [get_bd_pins AXI_SMARTCONNECT_0/m_axi_rdata]

# Assign BD addresses
assign_bd_address -prefix {mem_axi4_axi_} $MEM_AXI4_AXI_0/s_axi_awaddr

# Validate the design
validate_bd_design

# Save the design
save_bd_design
