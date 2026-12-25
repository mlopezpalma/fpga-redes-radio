# Set the maximum number of threads to 4
set_param general.maxThreads 4

# Create a new project
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agregar el repositorio de IP (reemplaza la ruta con la tuya)
add_files [glob -nocomplain /path/to/ip_repo/libro-fpga/libro/sdram_axi/1.0/*.xci]

# Create a new block design
create_bd_design -name kv260_brd

# Add the Zynq UltraPS block
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:4.9 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS7_ENABLE 1] $zynq_ultra_ps_e_0

# Apply the board preset
apply_board_preset -board_part xilinx.com:kv260_som:part0:1.4

# Create a new AXI Master block for the HPM0 FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_master:2.1 axi_master_0
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH 32] $axi_master_0

# Create a new clocking block for the pl_clk0
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:5.2 clk_wiz_0
set_property -dict [list CONFIG.CLKIN_NAME {pl_clk0} CONFIG.CLKOUT_NAME {pl_clk0}] $clk_wiz_0

# Create a new AXI SmartConnect block for the s_axi to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 axi_smartconnect_0
set_property -dict [list CONFIG.S_AXI_NAME {s_axi}] $axi_smartconnect_0

# Create a new Processor System Reset block for the aresetn
create_bd_cell -type ip -vlnv xilinx.com:ip:psu_reset_polarity:1.13 psu_reset_polarity_0
set_property -dict [list CONFIG.RESET_POLARITY 1] $psu_reset_polarity_0

# Create a new SDRAM AXI block for the s_axis_pet and m_axis_lec
create_bd_cell -type ip -vlnv libro-fpga:libro:sdram_axi:1.0 sdram_axi_0
set_property -dict [list CONFIG.S_AXI_NAME {s_axi} CONFIG.M_AXI_WIDTH 64] $sdram_axi_0

# Create a new SDRAM block for the sd_dq_i, sd_dq_o and sd_dq_oe
create_bd_cell -type ip -vlnv xilinx.com:ip:sdram_16k:1.0 sdram_16k_0
set_property -dict [list CONFIG.SD_DQ_I_NAME {sd_dq_i} CONFIG.SD_DQ_O_NAME {sd_dq_o} CONFIG.SD_DQ_OE_NAME {sd_dq_oe}] $sdram_16k_0

# Connect the blocks
connect_bd_net -net pl_clk0 [get_bd_pins clk_wiz_0/clkout]
connect_bd_net -net aresetn [get_bd_pins psu_reset_polarity_0/reset_n]
connect_bd_net -net s_axi [get_bd_pins axi_smartconnect_0/s_axi]
connect_bd_net -net m_axis_lec [get_bd_pins sdram_axi_0/m_axis_lec]
connect_bd_net -net s_axis_pet [get_bd_pins sdram_axi_0/s_axis_pet]

# Assign addresses
assign_bd_address -interface axi -addr 0x00000000 -size 32M -name s_axi

# Validate the design
validate_bd_design

# Save the design
save_bd_design
