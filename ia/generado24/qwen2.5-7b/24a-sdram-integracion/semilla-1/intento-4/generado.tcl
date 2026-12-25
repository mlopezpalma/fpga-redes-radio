puts "Loading design and setting parameters..."
set_param general.maxThreads 4

# Open the project
open_project my_project.xpr

# Create a new block design
create_bd_design "KV260_Design"

# Add Zynq Ultra PS E component to the design
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0

# Apply board preset for KV260 SOM
apply_board_preset zynq_ultra_ps_e_0 "xilinx.com:kv260_som:part0:1.4"

# Configure M_AXI_HPM0_FPD interface with 32-bit width and connect to PS
set_property -dict [list CONFIG.ACLKEN_SRC {PL_CLK0} CONFIG.ACLKEN_POLARITY {ACTIVE_HIGH}] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_port -dir O -type axi -width 32 M_AXI_HPM0_FPD
set_property range 1048576 [get_bd_ports M_AXI_HPM0_FPD]

# Connect M_AXI_HPM0_FPD to AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {4}] [get_bd_cells axi_interconnect_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI]

# Add SDRAM AXI IP and connect to PS
create_ip -name sdram_axi -version 1.0 -vendor livro-fpga.com -library livro -module_name sdram_axi_0
set_property -dict [list CONFIG.S_AXI_ACLK_SRC {PL_CLK0} CONFIG.ARESETN_SRC {PS_RST}] [get_ips sdram_axi_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_AXI] [get_bd_intf_pins sdram_axi_0/S_AXI]

# Connect SDRAM AXI to external ports
create_bd_port -dir IO -type axi -width 64 s_axis_pet
create_bd_port -dir O -type axi -width 32 m_axis_lec

# Set clock and reset properties for SD RAM AXI IP
set_property -dict [list CONFIG.ACLK_SRC {PL_CLK0} CONFIG.ARESETN_SRC {PS_RST}] [get_ips sdram_axi_0]

# Connect SDRAM pins to external ports without tristate buffer
create_bd_port -dir I -type axi -width 8 sd_dq_i
create_bd_port -dir O -type axi -width 8 sd_dq_o
create_bd_port -dir O -type axi -width 1 sd_dq_oe

# Connect interrupt to PS IRQ0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property -dict [list CONFIG.C_AUX_RESETNAME {ps_aux_resetn} CONFIG.C_EXT_RST_WIDTH {EXTRA}] [get_bd_cells proc_sys_reset_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins proc_sys_reset_0/slowest_sync_out]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins sdram_axi_0/aresetn]

# Connect interrupt to PS IRQ0
connect_bd_net [get_bd_pins sdram_axi_0/pl_ps_irq0] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Assign addresses and validate the design
assign_bd_address
validate_bd_design

puts "Design setup complete. Validate BD design to ensure no errors."
