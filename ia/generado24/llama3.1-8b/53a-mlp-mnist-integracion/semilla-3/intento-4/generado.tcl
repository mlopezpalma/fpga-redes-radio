# Abrir o crear un proyecto
if { [info exists ::env(VIVADO_PROJECT)] } {
  open_project -reset $::env(VIVADO_PROJECT)
} else {
  create_project -name kv260_design -part xilinx.com:zynq_ultra:kv260:1.4
}

# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create the Zynq UltraPS block with the preset for the KV260 board part
create_bd_design -name zynq_ultra_ps_e
set_property -dict [list CONFIG.PART {xilinx.com:zynq_ultra:kv260:1.4}] [get_bd_cells zynq_ultra_ps_e]

# Configure the M_AXI_HPM0_FPD interface to 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_DATA_WIDTH {32}] [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD]

# Set the clock frequency of pl_clk0 to 100 MHz
set_property -dict [list CONFIG.PL_CLK0_FREQ {100.000000}] [get_bd_pins zynq_ultra_ps_e/pl_clk0]

# Create a processor system reset block
proc_sys_reset -name psu_reset_s

# Connect the PS and slaves using smartconnect
smartconnect -from [get_bd_intf_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] -to [get_bd_intf_pins psu_reset_s/S_AXI]

# Create an MLP AXI interface IP block with 64-bit s_axis_img and 40-bit m_axis_c
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_axi:1.0 mlp_axi_0
set_property -dict [list CONFIG.S_AXIS_IMG_DATA_WIDTH {64} CONFIG.M_AXIS_C_DATA_WIDTH {40}] [get_bd_intf_pins mlp_axi_0/S_AXIS_IMG]
set_property -dict [list CONFIG.M_AXIS_C_DATA_WIDTH {40}] [get_bd_intf_pins mlp_axi_0/M_AXIS_C]

# Create an AXI DMA block without Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_rtl:2.1 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_intf_pins axi_dma_0/MM2S]
set_property -dict [list CONFIG.M_AXIS_C_DATA_WIDTH {40}] [get_bd_intf_pins mlp_axi_0/M_AXIS_C]

# Create an Axis Subset Converter block to convert 5 bytes to 8 bytes with tlast
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_v2_1 axis_subset_converter_0
set_property -dict [list CONFIG.M_DATA_WIDTH {40} CONFIG.S_DATA_WIDTH {64}] [get_bd_intf_pins axis_subset_converter_0/M_AXIS_C]
set_property -dict [list CONFIG.TLAST_VALUE {1}] [get_bd_pins axis_subset_converter_0/tlast]

# Connect the AXI DMA block to the smartconnect
smartconnect -from [get_bd_intf_pins axi_dma_0/MM2S] -to [get_bd_intf_pins mlp_axi_0/S_AXIS_IMG]
smartconnect -from [get_bd_intf_pins mlp_axi_0/M_AXIS_C] -to [get_bd_intf_pins axis_subset_converter_0/M_AXIS_C]

# Connect the MM2S and S2MM interfaces to the smartconnect
smartconnect -from [get_bd_intf_pins axi_dma_0/MM2S] -to [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD]
smartconnect -from [get_bd_intf_pins axis_subset_converter_0/M_AXIS_C] -to [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD]

# Connect the interrupts to the PS IRQ
xlconcat -name irq_concat
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_bd_cells irq_concat]
connect_bd_net -net mlp_axi_0/mm2s_introut [get_bd_pins irq_concat/In1]
connect_bd_net -net axi_dma_0/s2mm_introut [get_bd_pins irq_concat/In2]
connect_bd_net -net psu_reset_s/ps_reset_done [get_bd_pins irq_concat/In3]

# Assign the addresses of the blocks
assign_bd_address -tree [get_bd_design zynq_ultra_ps_e] -type ip [list libro-fpga:libro:mlp_axi:1.0 mlp_axi_0]
assign_bd_address -tree [get_bd_design zynq_ultra_ps_e] -type ip [list xilinx.com:ip:axi_dma_rtl:2.1 axi_dma_0]

# Validate the design
validate_bd_design -design_name zynq_ultra_ps_e -check_forWarnings false -check_forErrors false
