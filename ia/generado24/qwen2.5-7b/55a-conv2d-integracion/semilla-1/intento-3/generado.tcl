create_project kv260_dsekv260_rtlsyn vivado -part xck26-sfvc784-2LV-c

set_param general.maxThreads 4

create_ip -name zynq_ultra_ps_e -vendor xilinx.com -library ip -module_name zynq_ultra_ps_e_0 -version 3.5
generate_target all [get_files *zynq_ultra_ps_e*]

create_bd_design kv260_dsekv260_rtlsyn

create_ip -name proc_sys_reset -vendor xilinx.com -library ip -module_name proc_sys_reset_0 -version 5.0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

create_ip -name smartconnect -vendor xilinx.com -library ip -module_name smartconnect_0 -version 1.0
set_property -dict [list CONFIG.S_AXI_BASEADDR {0x40000000} CONFIG.S_AXI_HIGHADDR {0x4fffffff}] [get_bd_cells smartconnect_0]

create_ip -name libro-fpga -vendor xilinx.com -library ip -module_name cnn_axi_0 -version 1.0
set_property -dict [list CONFIG.s_axis_pix_width {8} CONFIG.m_axis_car_width {64} CONFIG.tuser_start_of_image {true}] [get_ips cnn_axi_0]

create_ip -name axi_dma -vendor xilinx.com -library ip -module_name axi_dma_0 -version 7.1
set_property -dict [list CONFIG.S_AXIS_MM2S_TDATA_NUM_BYTES {1} CONFIG.M_AXI_S2MM_DATA_WIDTH {64}] [get_bd_cells axi_dma_0]

create_ip -name axis_subset_converter -vendor xilinx.com -library ip -module_name axis_subset_converter_0 -version 1.0
set_property -dict [list CONFIG.TUSER_WIDTH {1} CONFIG.S_AXIS_TDATA_WIDTH {8} CONFIG.M_AXIS_TDATA_WIDTH {64}] [get_ips axis_subset_converter_0]

create_ip -name xlconcat -vendor xilinx.com -library ip -module_name xlconcat_0 -version 2.1
set_property -dict [list CONFIG.NUM_PORTS {2} CONFIG.IN0_WIDTH {32}] [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_pins axi_dma_0/M_AXI_MM2S_AWADDR] [get_bd_pins xlconcat_0/in0]
connect_bd_net [get_bd_pins axi_dma_0/M_AXI_S2MM_ARADDR] [get_bd_pins xlconcat_0/in1]

create_bd_pin -dir O -type ap_interrupt axi_dma_0/apInterrupt
set_property -dict [list CONFIG.INTERRUPT_TYPE {pl_ps_irq0}] [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins axi_dma_0/apInterrupt] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

assign_bd_address -address_block_name mm2s_addr [get_bd_addr_segs {zynq_ultra_ps_e_0/S_AXI_HP0} 16]
assign_bd_address -address_block_name s2mm_addr [get_bd_addr_segs {zynq_ultra_ps_e_0/S_AXI_HP0} 32]

validate_bd_design
