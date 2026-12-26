# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project kv260_project -part xck26-sfvc784-2LV-c -board_part xilinx.com:kv260_som:part0:1.4

# Create a new design within the project
create_bd_design -name kv260_design

# Add the Zynq UltraScale+ MPSoC IP block with the preset for the KV260 board
add_zynq_ultra_ps_e {/kv260_design/zynq_ultra_ps_e_0} [get_bd_cells /kv260_design] -part xck26-sfvc784-2LV-c -board_part xilinx.com:kv260_som:part0:1.4

# Configure the M_AXI_HPM0_FPD interface
set_property -dict [list CONFIG.AXIM_WIDTH {32} CONFIG.AXI_SLAVE_SSIZE {32}] [get_bd_intf_pins /kv260_design/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Set the clock frequency of pl_clk0 to 100 MHz
set_property -dict [list CONFIG.FREQ_HZ {100000000} CONFIG.PHASE {0}] [get_bd_pins /kv260_design/pl_clk0]

# Create a sysreset block and connect it to the PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.1 kv260_design.proc_sys_reset_0
set_property -dict [list CONFIG.C_RESET_ENABLE {1} CONFIG.C_SPAN {1}] [get_bd_cells /kv260_design/proc_sys_reset_0]
connect_bd_intf_pin -net /kv260_design/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD [get_bd_intf_pins /kv260_design/proc_sys_reset_0/s_axi_aresetn]

# Create a smartconnect block to connect the PS to the AXI4-Lite slaves
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.1 kv260_design.smartconnect_0
set_property -dict [list CONFIG.AXI_SLAVE_SSIZE {32} CONFIG.AXI_MASTER_SSIZE {32}] [get_bd_intf_pins /kv260_design/smartconnect_0/S_AXI]
connect_bd_intf_pin -net /kv260_design/proc_sys_reset_0/M_AXI_HPM0_FPD [get_bd_intf_pins /kv260_design/smartconnect_0/M_AXI]

# Add the IP blocks for the espectrograma_axi and palabras_axi interfaces
add_ip -module_name espectrograma_axi kv260_design.espectrograma_axi_0 -type ip -vlnv libro-fpga:libro:espectrograma_axi:1.0
set_property -dict [list CONFIG.S_AXIS_X_WIDTH {16} CONFIG.M_AXIS_L_WIDTH {8}] [get_bd_intf_pins /kv260_design/espectrograma_axi_0/S_AXIS_X]
add_ip -module_name palabras_axi kv260_design.palabras_axi_0 -type ip -vlnv libro-fpga:libro:palabras_axi:1.0
set_property -dict [list CONFIG.S_AXIS_ESP_WIDTH {64} CONFIG.M_AXIS_C_WIDTH {40}] [get_bd_intf_pins /kv260_design/palabras_axi_0/S_AXIS_ESP]

# Add an axis_dwidth_converter to convert the data width from 1 byte to 8 bytes
add_ip -module_name axis_dwidth_converter kv260_design.axis_dwidth_converter_0 -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1
set_property -dict [list CONFIG.AXI_DATA_WIDTH {8}] [get_bd_intf_pins /kv260_design/axis_dwidth_converter_0/M_AXIS]
connect_bd_intf_pin -net /kv260_design/palabras_axi_0/M_AXIS_C [get_bd_intf_pins /kv260_design/axis_dwidth_converter_0/S_AXIS]

# Add an axi_dma block with Scatter Gather enabled
add_ip -module_name axi_dma kv260_design.axi_dma_0 -type ip -vlnv xilinx.com:ip:axi_dma:2.1
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_intf_pins /kv260_design/axi_dma_0/MM2S]
connect_bd_intf_pin -net /kv260_design/espectrograma_axi_0/M_AXIS_L [get_bd_intf_pins /kv260_project/axis_subset_converter_0/S_AXIS]

# Add an axis_subset_converter to convert the data width from 5 bytes to 8 bytes with tlast
add_ip -module_name axis_subset_converter kv260_design.axis_subset_converter_0 -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1
set_property -dict [list CONFIG.AXI_DATA_WIDTH {8} CONFIG.TLAST_WIDTH {1}] [get_bd_intf_pins /kv260_design/axis_subset_converter_0/M_AXIS]
connect_bd_intf_pin -net /kv260_project/axi_dma_0/S2MM [get_bd_intf_pins /kv260_project/axis_subset_converter_0/S_AXIS]

# Connect the M_AXI_MM2S and M_AXI_S2MM interfaces to the S_AXI_HP0_FPD interface
connect_bd_intf_pin -net /kv260_design/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD [get_bd_intf_pins /kv260_project/axi_dma_0/MM2S]
connect_bd_intf_pin -net /kv260_project/axi_dma_0/S2MM [get_bd_intf_pins /kv260_design/zynq_ultra_ps_e_0/M_AXI_S2MM]

# Create an xlconcat block to concatenate the IRQ signals
add_ip -module_name xlconcat kv260_design.xlconcat_0 -type ip -vlnv xilinx.com:ip:xlconcat:2.1
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_bd_cells /kv260_design/xlconcat_0]
connect_bd_intf_pin -net /kv260_design/espectrograma_axi_0/M_AXIS_L_TREADY [get_bd_intf_pins /kv260_project/xlconcat_0/In[2]]
connect_bd_intf_pin -net /kv260_design/palabras_axi_0/M_AXIS_C_TREADY [get_bd_intf_pins /kv260_project/xlconcat_0/In[1]]
connect_bd_intf_pin -net /kv260_project/axi_dma_0/MM2S_TREADY [get_bd_intf_pins /kv260_project/xlconcat_0/In[0]]

# Assign addresses to the IP blocks
assign_bd_address -interface aximm -addr 0x40000000 -size 32KV260_design/espectrograma_axi_0/S_AXI]
assign_bd_address -interface aximm -addr 0x80000000 -size 64KV260_design/palabras_axi_0/S_AXI]

# Validate the design
validate_bd_design

# Check for errors and critical warnings
report_utilization -file kv260_project_utilization.rpt
report_summary -file kv260_project_summary.rpt
