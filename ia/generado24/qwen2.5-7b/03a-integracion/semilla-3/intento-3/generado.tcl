set_param general.maxThreads 4
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Add kv260 block design with zynq_ultra_ps_e
create_bd_design "kv260"
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PRESET {KV260} CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE_SRC USER CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE 32 CONFIG.PL_CLK0_FREQ.VALUE_SRC USER CONFIG.PL_CLK0_FREQ.VALUE 100000000 CONFIG.PL_PSIRQ_ENABLE.VALUE_SRC USER CONFIG.PL_PSIRQ_ENABLE.VALUE 1] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 smart_connect_0

# Add Horner IP core
apply_bd_automation -rule xil_default_loc -enable [get_bd_cells horner_0]
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_bd_cells horner_0]

# Add AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:6.2 axi_dma_0
set_property -dict [list CONFIG.M_AXIS_MM2S_TDATA_WIDTH.VALUE_SRC USER CONFIG.M_AXIS_MM2S_TDATA_WIDTH.VALUE {16} CONFIG.S_AXIS_S2MM_TDATA_WIDTH.VALUE_SRC USER CONFIG.S_AXIS_S2MM_TDATA_WIDTH.VALUE {16}] [get_bd_cells axi_dma_0]
create_bd_pin -dir O -type ap_axis s_axis_x
create_bd_pin -dir I -type ap_axis m_axis_y
apply_bd_automation -rule xil_default_loc -enable [get_bd_pins axi_dma_0/M_AXIS_MM2S]
apply_bd_automation -rule xil_default_loc -enable [get_bd_pins axi_dma_0/S_AXIS_S2MM]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins xlconcat_0/Out] pl_ps_irq0

# Connect M_AXI_HPM0_FPD to S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_MI 2 CONFIG.NUM_SI 1] [get_bd_cells axi_interconnect_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_interconnect_0/M00_ACLK]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_ACLK] pl_clk0
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_interconnect_0/M00_ARESETN]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M01_ARESETN] pl_peripheral_aresetn
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_dma_0/S_AXI_LITE]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_ACLK] pl_clk0
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S01_ACLK] pl_clk0
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_ARESETN] pl_peripheral_aresetn
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S01_ARESETN] pl_peripheral_aresetn
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] s_axis_x
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] m_axis_y

# Connect interrupt signals to PL PS IRQ0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS 2] [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_0/Out]

# Validate and save the design
validate_bd_design
save_project
