# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project (no design yet)
create_project -name kv260_design

# Create a new block design
create_bd_design -name kv260_design

# Add the Zynq UltraScale+ MPSoC IP core with the preset for the Kria KV260 board
add_zynq_ultra_ps_e {/kv260_design/zynq_ultra_ps_e_0} -part xck26-sfvc784-2LV-c

# Configure the M_AXI_HPM0_FPD interface
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_intf_pins /kv260_design/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Set the clock frequency for pl_clk0
set_property -dict [list CONFIG.pl_clk0_FREQ {100.000000}] [get_bd_pins /kv260_design/pl_clk0]

# Create a proc_sys_reset IP core
add_ip -module_name proc_sys_reset -path /kv260_design/proc_sys_reset_0

# Create smartconnects between the PS and the AXI4-Lite slaves
connect_bd_intf_net -intf1 /kv260_design/zynq_ultra_ps_e_0/S_AXI -intf2 /kv260_design/mlp_hls4ml_axi_0/M00_AXI
connect_bd_intf_net -intf1 /kv260_design/zynq_ultra_ps_e_0/AXI_HP0_FPD -intf2 /kv260_design/axi_dma_0/S_AXIS_MM2S

# Create the MLP HLS4ML AXI IP core
add_ip -module_name libro-fpga:libro:mlp_hls4ml_axi:1.0 -path /kv260_design/mlp_hls4ml_axi_0 -dir {../../ip/ip_vivado.py}
set_property -dict [list CONFIG.s_axis_x_WIDTH {320} CONFIG.m_axis_z_WIDTH {216}] [get_bd_cells /kv260_design/mlp_hls4ml_axi_0]

# Create the AXI DMA IP core
add_ip -module_name axi_dma -path /kv260_design/axi_dma_0 -dir {../../ip/ip_vivado.py}
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells /kv260_design/axi_dma_0]

# Create axis_dwidth_converter IP cores
add_ip -module_name axis_dwidth_converter -path /kv260_design/dwidth_converter_1 -dir {../../ip/ip_vivado.py}
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {8} CONFIG.M_AXIS_DATA_WIDTH {40}] [get_bd_cells /kv260_design/dwidth_converter_1]
add_ip -module_name axis_dwidth_converter -path /kv260_design/dwidth_converter_2 -dir {../../ip/ip_vivado.py}
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {27} CONFIG.M_AXIS_DATA_WIDTH {8}] [get_bd_cells /kv260_design/dwidth_converter_2]

# Connect the dwidth converters to the MLP HLS4ML AXI IP core
connect_bd_intf_net -intf1 /kv260_design/mlp_hls4ml_axi_0/M00_AXI -intf2 /kv260_design/dwidth_converter_1/S_AXIS
connect_bd_intf_net -intf1 /kv260_design/mlp_hls4ml_axi_0/M00_AXI -intf2 /kv260_design/dwidth_converter_2/M_AXIS

# Connect the AXI DMA IP core to the S_AXI_HP0_FPD interface
connect_bd_intf_net -intf1 /kv260_design/zynq_ultra_ps_e_0/AXI_HP0_FPD -intf2 /kv260_design/axi_dma_0/M_AXI_MM2S

# Create an xlconcat IP core to generate interrupts
add_ip -module_name xlconcat -path /kv260_design/xlconcat_1 -dir {../../ip/ip_vivado.py}

# Connect the xlconcat IP core to the pl_ps_irq0 pin
connect_bd_net -net /kv260_design/pl_ps_irq0 [get_bd_pins /kv260_design/xlconcat_1/In0]

# Assign addresses for the AXI interfaces
assign_bd_address -interface m_axi -addr 0x40000000 -base_addr 0x40000000 -region 0 /kv260_design/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD

# Create a board file to specify the Kria KV260 SOM
create_bd_board kv260_som

# Set the board part for the Zynq UltraScale+ MPSoC IP core
set_property -dict [list CONFIG.board_part {xilinx.com:kv260_som:part0:1.4}] [get_bd_cells /kv260_design/zynq_ultra_ps_e_0]

# Add a constraint to specify the board part for the Zynq UltraScale+ MPSoC IP core
set_property -dict [list CONFIG.board_part {xilinx.com:kv260_som:part0:1.4}] [get_bd_cells /kv260_design/zynq_ultra_ps_e_0]

# Validate the design without errors or critical warnings
validate_bd_design -design kv260_design -flow {Synthesis} -lint only_critical
