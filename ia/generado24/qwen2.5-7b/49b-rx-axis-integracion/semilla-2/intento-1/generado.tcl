set_param general.maxThreads 4
create_project kv260_dut kv260_dut -part xck26-sfvc784-2LV-c
add_files [glob -directory ip_repo -pattern "*.xci"] -ip

# Create Zynq Ultra PS with board preset
create_bd_design "ZynqUltraPS"
set bd_name [get_property NAME [current_bd_instance .]]
apply_bd_automation -rule xilinx.com:bd_rule:zynquplus -config { BoardPart "xilinx.com:kv260_som:part0:1.4" }  $bd_name

# Create AXI Interconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 hpm0_fpd_interconnect_0
set_property -dict [list CONFIG.NUM_MI {8} CONFIG.NUM_SI {4}] [get_bd_cells hpm0_fpd_interconnect_0]

# Create PL clock and interrupt
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset pl_reset_0
create_bd_pin -dir O -from 3 -to 0 pl_clk0
create_bd_pin -dir O -name pl_ps_irq0

# Connect PL Reset
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/S00_ACLK] [get_bd_pins pl_reset_0/slowest_sync_clk]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/S00_ARESETN] [get_bd_pins pl_reset_0/peripheral_aresetn]

# Create Book FPGA IP
create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:rx_axis_axi:1.0 rx_axis_axi_0
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.S_AXIS_TLAST {true} CONFIG.PAQ_SAMPLES {49}] [get_bd_cells rx_axis_axi_0]
create_bd_pin -dir O -from 3 -to 0 m_axis_Q
create_bd_pin -dir O -from 3 -to 0 m_axis_I
create_bd_pin -dir I -name s_axi_control
create_bd_pin -dir O -name d_r
create_bd_pin -dir O -name d_f
create_bd_pin -dir O -name fr_r
create_bd_pin -dir O -name fr_f

# Connect Book FPGA IP to AXI Interconnect
connect_bd_intf_net [get_bd_intf_pins hpm0_fpd_interconnect_0/S01_AXI] [get_bd_intf_pins rx_axis_axi_0/M_AXI]

# Create DMA IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S2MM_SCATTER_GATHER {false} CONFIG.S2MM_NUM_DATA_SLOTS {1}] [get_bd_cells axi_dma_0]
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXIS_S2MM
create_bd_pin -dir O -name M_AXI_S2MM
create_bd_pin -dir I -name S_AXI_LITE

# Connect DMA to AXI Interconnect and PS
connect_bd_intf_net [get_bd_intf_pins hpm0_fpd_interconnect_0/S08_AXI] [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]
connect_bd_intf_net [get_bd_intf_pins hpm0_fpd_interconnect_0/S06_ACLK] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_bd_pins axi_dma_0/s_axi_aresetn] [get_bd_pins pl_reset_0/peripheral_aresetn]
create_bd_pin -dir O -name s2mm_introut
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M08_ACLK] [get_bd_pins axi_dma_0/s2mm_axis_aclk]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M08_TDATA_VALID] [get_bd_pins axi_dma_0/s2mm_axis_tvalid]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M08_TLAST] [get_bd_pins axi_dma_0/s2mm_axis_tlast]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M08_TDATA] [get_bd_pins axi_dma_0/s2mm_axis_tdata]

# Connect DMA S_AXIS_S2MM to Book FPGA IP
connect_bd_intf_net [get_bd_intf_pins rx_axis_axi_0/S_AXIS] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# Connect interrupts and address
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M06_ACLK] [get_bd_pins pl_reset_0/slowest_sync_clk]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M06_TDATA_VALID] [get_bd_pins axi_dma_0/m2s_axis_tvalid]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M06_TLAST] [get_bd_pins axi_dma_0/m2s_axis_tlast]
connect_bd_net [get_bd_pins hpm0_fpd_interconnect_0/M06_TDATA] [get_bd_pins axi_dma_0/m2s_axis_tdata]

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect_0
set_property -dict [list CONFIG.NUM_SI {4} CONFIG.NUM_MI {8}] [get_bd_cells smartconnect_0]
connect_bd_intf_net [get_bd_intf_pins hpm0_fpd_interconnect_0/S02_ACLK] [get_bd_pins smartconnect_0/ACLK]
connect_bd_net [get_bd_pins smartconnect_0/ARESETN] [get_bd_pins pl_reset_0/peripheral_aresetn]

# Connect PS to SmartConnect
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_LITE] [get_bd_intf_pins smartconnect_0/M05_ACLK]
connect_bd_net [get_bd_pins smartconnect_0/M05_TDATA_VALID] [get_bd_pins axi_dma_0/m2s_axis_tvalid]

# Connect Book FPGA IP to SmartConnect
connect_bd_intf_net [get_bd_intf_pins rx_axis_axi_0/S_AXIS] [get_bd_intf_pins smartconnect_0/M01_ACLK]
connect_bd_net [get_bd_pins smartconnect_0/M01_TDATA_VALID] [get_bd_pins axi_dma_0/m2s_axis_tvalid]

# Assign addresses and validate design
assign_bd_address
validate_bd_design

# Juez validation with IP from repository
exec tools/ip_vivado.py -validate -ip_repo ip_repo
