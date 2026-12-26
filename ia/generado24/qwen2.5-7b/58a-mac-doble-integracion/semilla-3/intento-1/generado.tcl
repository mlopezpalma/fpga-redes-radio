set_param general.maxThreads 4
create_project kv260_digital_system kv260_digital_system -part xck26-sfvc784-2LV-c
add_files [glob tools/ip_vivado.py]
update_compile_order -fileset sources_1

# Create Zynq Ultra PS with preset board configuration
create_bd_design zynq_ultra_ps_e_0
apply_bd_automation -rule xilinx.com:bd_rule:zynq -config {board_part xilinx.com:kv260_som:part0:1.4} [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.PCW_PL_PS_UPLINK_SPEED {1000MBPS}] [get_bd_cells zynq_ultra_ps_e_0]

# Create M_AXI_HPM0_FPD and PL PS IRQ
create_bd_port -dir O -from 31 -to 0 M_AXI_HPM0_FPD
create_bd_port -dir O pl_ps_irq0

# Add proc_sys_reset and smartconnect IP
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 axi_interconnect_0

# Connect proc_sys_reset to smartconnect
connect_bd_net [get_ports pl_ps_irq0] [get_bd_pins sys_reset_0/peripheral_aresetn]
connect_bd_addr_port [get_bd_pins axi_interconnect_0/S_AXI_ARESETN] [get_bd_pins sys_reset_0/arst_peripheral_aresetn]

# Add MAC_Doble_AXI IP
create_bd_cell -type ip -vlnv libro-fpga:libro:mac_doble_axi:1.0 mac_doble_axi_0

# Connect MAC_Doble_AXI to axis_subset_converter and axi_dma
create_bd_port -dir O -from 23 -to 0 s_axis_trio
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 subset_converter_0
connect_bd_net [get_ports pl_clk0] [get_bd_pins mac_doble_axi_0/pl_clk0]
connect_bd_net [get_ports pl_clk0] [get_bd_pins subset_converter_0/aclk]
connect_bd_net [get_ports pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_ports s_axis_trio] [get_bd_pins mac_doble_axi_0/s_axis_trio]
connect_bd_net [get_ports m_axis_y] [get_bd_pins subset_converter_0/m_axis]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:6.3 axi_dma_0
set_property -dict [list CONFIG.SIMPLE_PRMRY_DATATYPE 1] [get_bd_cells axi_dma_0]
connect_bd_net [get_ports pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_ports s_axis_trio] [get_bd_pins axi_dma_0/mm2s_s_AXIS_TDATA]
connect_bd_net [get_ports m_axis_y] [get_bd_pins axi_dma_0/s2mm_m_AXIS_TDATA]

# Add MM2S and S2MM channels
create_bd_port -dir O M_AXI_MM2S
create_bd_port -dir I M_AXI_S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 subset_converter_1
connect_bd_net [get_ports pl_clk0] [get_bd_pins subset_converter_1/aclk]
connect_bd_net [get_ports M_AXI_MM2S] [get_bd_pins axi_dma_0/mm2s_s_AXIS_ACLK]
connect_bd_net [get_ports s_axis_trio] [get_bd_pins subset_converter_1/s_axis_tdata]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 subset_converter_2
connect_bd_net [get_ports pl_clk0] [get_bd_pins subset_converter_2/aclk]
connect_bd_net [get_ports M_AXI_S2MM] [get_bd_pins axi_dma_0/s2mm_m_AXIS_ACLK]
connect_bd_net [get_ports m_axis_y] [get_bd_pins subset_converter_2/m_axis_tdata]

# Connect MM2S and S2MM to interconnect
connect_bd_net [get_ports M_AXI_MM2S] [get_bd_pins axi_interconnect_0/M_AXI_HPM0_FPD]
connect_bd_net [get_ports M_AXI_S2MM] [get_bd_pins axi_interconnect_0/M_AXI_HPM0_FPD]

# Connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_instance xlconcat_0/IN0 [create_bd_port -dir O -from 31 -to 0 IN0]
add_instance xlconcat_0/IN1 [create_bd_port -dir O -from 31 -to 0 IN1]
connect_bd_net [get_ports pl_ps_irq0] [get_bd_pins sys_reset_0/peripheral_aresetn]
connect_bd_net [get_ports pl_ps_irq0] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_ports IN0] [get_bd_pins axi_dma_0/m_axi_MM2S_AWVALID]
connect_bd_net [get_ports IN1] [get_bd_pins axi_dma_0/m_axi_S2MM_ARVALID]

# Validate and assign addresses
validate_bd_design -no_partial_validate
assign_bd_address

puts "Design created successfully. Use 'make' or equivalent to package IP and validate."
