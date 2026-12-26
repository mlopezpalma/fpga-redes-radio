# Set parameters for the design
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Source the IP repository
source /path/to/ip_dir/libro-fpga/libro/1.0/mem_axi4_axi.xpfm

# Create the Zynq UltraPS block with apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.3.10 zynq_ultra_ps_e_0 -path /kv260_design/zynq_ultra_ps_e_0

# Apply the board preset for the KV260 SOM
apply_board_preset -board xilinx.com:kv260_som:part0:1.4

# Create a 32-bit M_AXI_HPM0_FPD interface
create_bd_intf_ip -interface m_axi_hpm0_fpd_0 -vlnv xilinx.com:ip:axi_inf:2.0 m_axi_hpm0_fpd_0 -path /kv260_design/m_axi_hpm0_fpd_0

# Create a 32-bit S_AXI_HP0_FPD interface
create_bd_intf_ip -interface s_axi_hp0_fpd_0 -vlnv xilinx.com:ip:axi_inf:2.0 s_axi_hp0_fpd_0 -path /kv260_design/s_axi_hp0_fpd_0

# Set up the M_AXI_HPM0_FPD interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $m_axi_hpm0_fpd_0

# Create a clocking block for pl_clk0 at 100 MHz
create_bd_clock -period 10.000000 -name pl_clk0 -path /kv260_design/pl_clk0

# Create the AXI SmartConnect between PS and M_AXI_HPM0_FPD
create_bd_intf_ip -interface axi_smartconnect_0 -vlnv xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0 -path /kv260_design/axi_smartconnect_0

# Set up the AXI SmartConnect interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $axi_smartconnect_0

# Create a Processor System Reset for aresetn
create_bd_intf_ip -interface processor_system_reset_0 -vlnv xilinx.com:ip:proc_sys_reset:5.0 processor_system_reset_0 -path /kv260_design/processor_system_reset_0

# Create the AXI DMA block without Scatter-Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0 -path /kv260_design/axi_dma_0

# Set up the AXI DMA interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $axi_dma_0

# Create a Master-Only Slave (MOS) interface for MM2S
create_bd_intf_ip -interface mos_mm2s_0 -vlnv xilinx.com:ip:mos_axi:1.0 mos_mm2s_0 -path /kv260_design/mos_mm2s_0

# Set up the MOS interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $mos_mm2s_0

# Create a Slave-Only Master (SOM) interface for S_AXI_HP0_FPD
create_bd_intf_ip -interface som_saxi_hp0_fpd_0 -vlnv xilinx.com:ip:som_axi:1.0 som_saxi_hp0_fpd_0 -path /kv260_design/som_saxi_hp0_fpd_0

# Set up the SOM interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $som_saxi_hp0_fpd_0

# Connect the interfaces and clocks
connect_bd_intf_net -intf1 m_axi_hpm0_fpd_0 -intf2 axi_smartconnect_0
connect_bd_intf_net -intf1 s_axi_hp0_fpd_0 -intf2 som_saxi_hp0_fpd_0
connect_bd_intf_net -intf1 mos_mm2s_0 -intf2 axi_dma_0
connect_bd_intf_net -intf1 processor_system_reset_0 -intf2 zynq_ultra_ps_e_0

# Assign addresses to the interfaces
assign_bd_address -interface m_axi_hpm0_fpd_0 [list 0x10000000 0x10000010]
assign_bd_address -interface s_axi_hp0_fpd_0 [list 0x40000000 0x40000010]

# Validate the design
validate_bd_design

# Source the IP repository for the libro-fpga:libro:mem_axi4_axi:1.0 block
source /path/to/ip_dir/libro-fpga/1.0/mem_axi4_axi.xpfm

# Create a new instance of the mem_axi4_axi block
create_bd_cell -type ip -vlnv libro-fpga:libro:mem_axi4_axi:1.0 mem_axi4_axi_0 -path /kv260_design/mem_axi4_axi_0

# Set up the mem_axi4_axi interface
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.AXI_ADDR_WIDTH {32}] $mem_axi4_axi_0

# Connect the interfaces and clocks
connect_bd_intf_net -intf1 mem_axi4_axi_0 -intf2 axi_smartconnect_0
