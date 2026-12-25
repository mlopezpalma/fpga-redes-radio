set_param general.maxThreads 4

# Set up the Block Design and Zynq UltraPS E with board preset
create_bd_design "kv260_block_design"

# Create Zynq UltraPS E instance with the board preset
set bd [get_bd_cells]
set_property -dict [list CONFIG.PRESET {xilinx.com:zynq_ultra_ps_e:1.4}] $bd

# Configure M_AXI_HPM0_FPD to 32 bits and pl_clk0 to 100 MHz
set_property -dict [list CONFIG.AXI_SLAVE_ADDR_WIDTH.VALUE_SRC USER CONFIG.AXI_SLAVE_ADDR_WIDTH {32} CONFIG.ACLK_FREQ {100000000}] $bd

# Add proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset sys_reset_0
set_property -dict [list CONFIG.C_FAMILY {zynq}] $sys_reset_0

# Add smartconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0
set_property -dict [list CONFIG.NUM_SI 1 CONFIG.NUM_MI 2] $sc_0

# Add cfar_axi IP
create_ip -name cfar_axi -version 1.0 -vendor libro-fpga.libro -library cfar_axi -module_name cfar_axi_0
set_property -dict [list CONFIG.S_AXIS_ESP_WIDTH.VALUE_SRC USER CONFIG.S_AXIS_ESP_WIDTH {48} CONFIG.M_AXIS_DET_WIDTH.VALUE_SRC USER CONFIG.M_AXIS_DET_WIDTH {8} CONFIG.M_AXIS_OCU_WIDTH.VALUE_SRC USER CONFIG.M_AXIS_OCU_WIDTH {16}] [get_ips cfar_axi_0]
create_bd_cell -type ip -vlnv [get_ips cfar_axi_0] cfar_axi_0

# Add axis_subset_converter
create_ip -name axis_subset_converter -version 1.2 -vendor xilinx.com -library ip -module_name axis_subset_converter_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES {8} CONFIG.S_AXIS_TDATA_WIDTH.VALUE_SRC USER CONFIG.S_AXIS_TDATA_WIDTH {64}] [get_ips axis_subset_converter_0]
create_bd_cell -type ip -vlnv [get_ips axis_subset_converter_0] axis_subset_converter_0

# Add axi_dma
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_TDATA_WIDTH.VALUE_SRC USER CONFIG.S_AXIS_TDATA_WIDTH {64} CONFIG.M_AXI_MM2S_DATA_WIDTH.VALUE_SRC USER CONFIG.M_AXI_MM2S_DATA_WIDTH {64} CONFIG.M_AXI_S2MM_DATA_WIDTH.VALUE_SRC USER CONFIG.M_AXI_S2MM_DATA_WIDTH {16}] [get_ips axi_dma_0]
create_bd_cell -type ip -vlnv [get_ips axi_dma_0] axi_dma_0

# Connect signals
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/S_AXIS_ESP] [get_bd_intf_pins axis_subset_converter_0/M_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_subset_converter_0/S_AXIS] [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins cfar_axi_0/M_AXIS_DET]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins cfar_axi_0/M_AXIS_OCU]

# Add axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES {8} CONFIG.MAX_DEPTH 64] $axis_data_fifo_0
create_bd_cell -type ip -vlnv [get_ips axis_data_fifo_0] axis_data_fifo_0

# Connect M_AXIS of cfar_axi to axis_data_fifo and then to an external port
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/M_AXIS_DET] [get_bd_intf_pins axis_data_fifo_0/M_AXIS]
connect_bd_port [get_bd_ports output_det] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]

# Connect M_AXI_MM2S and M_AXI_S2MM to S_AXI_HP0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins sc_0/M00_ACLK]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL] [get_bd_intf_pins sc_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins sc_0/M01_ACLK]

# Add xlconcat for interrupts
create_ip -name xlconcat -version 2.1 -vendor xilinx.com -library ip -module_name xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {4}] $xlconcat_0
create_bd_cell -type ip -vlnv [get_ips xlconcat_0] xlconcat_0

# Connect interrupts to xlconcat and then to pl_ps_irq0
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/pl_resetn] [get_bd_intf_pins sys_reset_0/sys_reset]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/pl_resetn] [get_bd_intf_pins sys_reset_0/sys_reset]
connect_bd_intf_net [get_bd_intf_pins sc_0/pl_resetn] [get_bd_intf_pins sys_reset_0/sys_reset]
connect_bd_intf_net [get_bd_intf_pins xlconcat_0/dout] [get_bd_ports pl_ps_irq0]

# Validate BD design
validate_bd_design

# Juez validation
source /path/to/holoscan/tools/ip_vivado.py validate_bd_design -ip_repo_path /path/to/your/ip_repo

# Open the project and run juez validation
open_project my_project.xpr
jtag chain detect
