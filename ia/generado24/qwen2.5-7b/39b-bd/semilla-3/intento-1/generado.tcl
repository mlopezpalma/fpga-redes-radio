set_param general.maxThreads 4
create_project -force kv260_som kv260_som -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1
create_bd_design "design_1"
apply_bd_styler -file kv260_som.tcl -dir BD -mode automatic

# Create Zynq PS and set properties
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PCW_PRESET_BANKS_LOGIC_EN {TRUE} CONFIG.PCW_PL2PL_VIDEO0_PERIPHERAL_ENABLE {true}] [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_period 10.0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
set_property CONFIG.C_M_AXI_HPM0_FPD_ADDR_WIDTH {32} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Create SVPWM IP
create_bd_cell -type ip -vlnv libro-fpga:libro:svpwm_axi:1.0 svpwm_axi_0
set_property CONFIG.C_S_AXI_ADDR_WIDTH {32} [get_bd_cells svpwm_axi_0]

# Create AXI4-Stream FIFO
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_fifo_mm_s axi_fifo_mm_s_0
set_property CONFIG.FS_DATA_WIDTH {16} [get_bd_cells axi_fifo_mm_s_0]
set_property CONFIG.PROTOCOL {AXI4_STREAM} [get_bd_cells axi_fifo_mm_s_0]

# Connect SVPWM IP to FIFO and external ports
connect_bd_intf_net -intfnet [get_bd_intf_nets s_axis_v] -master [get_bd_intf_pins svpwm_axi_0/s_axi]
connect_bd_intf_net -intfnet [get_bd_intf_nets m_axis_c] -slave [get_bd_intf_pins axi_fifo_mm_s_0/m_axis]

# Connect FIFO to external ports
connect_bd_port -s [get_bd_ports M_AXI_HPM0_FPD] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
connect_bd_port -s [get_bd_ports pl_clk0] [get_bd_pin zynq_ultra_ps_e_0/pl_clk0]
connect_bd_port -s [get_bd_ports pl_ps_irq0] [get_bd_pin zynq_ultra_ps_e_0/pl_ps_irq0]

# Connect SVPWM IP outputs to external ports
connect_bd_port -s [get_bd_ports pwm_a] [get_bd_pin svpwm_axi_0/pwm_a]
connect_bd_port -s [get_bd_ports pwm_b] [get_bd_pin svpwm_axi_0/pwm_b]
connect_bd_port -s [get_bd_ports pwm_c] [get_bd_pin svpwm_axi_0/pwm_c]

# Connect FIFO interrupt to PS interrupt
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_0
add_instance xlconcat_0/IN0 [create_bd_port -dir O -from 31 -to 0 {xlconcat_dout}]
add_instance xlconcat_0/IN1 [create_bd_port -dir O -from 31 -to 0 {xlconcat_dout_1}]
set_property CONFIG.NUM_PORTS {2} [get_bd_cells xlconcat_0]
connect_bd_intf_net [get_bd_intf_pins axi_fifo_mm_s_0/s_axis] [get_bd_ports IN0]
connect_bd_intf_net [get_bd_intf_pins svpwm_axi_0/irq] [get_bd_ports IN1]
connect_bd_port -s [get_bd_ports pl_ps_irq0] [get_bd_pin zynq_ultra_ps_e_0/pl_ps_irq0]

# Apply SmartConnect and Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processor_sys_0
set_property CONFIG.PCW_USE_M_AXI_GP0 {1} [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_templatedesign:smartconnect:1.0 -config {s00_reg {Master Auto} s00_rdy_en {Disable Rdy Enable}} [get_bd_intf_pins processor_sys_0/M_AXI_GP0]

# Validate design
validate_bd_design
assign_bd_address
