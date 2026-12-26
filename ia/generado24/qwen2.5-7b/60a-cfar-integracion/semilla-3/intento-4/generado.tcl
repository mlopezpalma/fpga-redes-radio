open_project my_project
set_top top_design
add_files -norecurse <path_to_your_ip_repo>/*.xci

set_param general.maxThreads 4
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PllRefClkSource "Board clock" CONFIG.AxiPerfMonInstnCE "1" CONFIG.M_AXI_HPM0_FPD_DataWidth 32 CONFIG.PL_clk0_source "Board clock" CONFIG.PL_clk0_freq 100.0 CONFIG.PL_reset_type "HARD"] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0
create_bd_cell -type ip -vlnv libro-fpga:libro:cfar_axi cfar_axi_0
set_property S_AXIS_ESP_DATA_WIDTH 48 [get_bd_cells cfar_axi_0]
set_property M_AXIS_DET_DATA_WIDTH 8 [get_bd_cells cfar_axi_0]
set_property M_AXIS_OCU_DATA_WIDTH 16 [get_bd_cells cfar_axi_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter axc_0
set_property S_AXIS_TDATA_NUM_BYTES 8 [get_ips axc_0]
set_property M_AXIS_TDATA_NUM_BYTES 6 [get_ips axc_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axdma_0
set_property MM2S_DATA_WIDTH 64 [get_ips axdma_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo adf_0
set_property FIFO_DEPTH 64 [get_bd_cells adf_0]
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/M_AXIS_DET] [get_bd_intf_pins adf_0/MI]
create_ip_instance -name xlconcat xl_concat_0
add_instance_param xl_concat_0 S00_DATA_WIDTH 8
add_instance_param xl_concat_0 S01_DATA_WIDTH 64
connect_bd_net [get_bd_pins sc_0/M00_AXIS] [get_bd_pins axc_0/S_AXIS]
connect_bd_net [get_bd_pins adf_0/MI_TLAST] [get_bd_pins cfar_axi_0/M_AXIS_OCU_TLAST]
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/S_AXIS_ESP] [get_bd_intf_pins axc_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins adf_0/MI] [get_bd_pins cfar_axi_0/M_AXIS_OCU]
connect_bd_intf_net [get_bd_intf_pins axdma_0/MM2S] [get_bd_intf_pins axc_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axdma_0/S2MM] [get_bd_intf_pins adf_0/MI]
connect_bd_intf_net [get_bd_intf_pins cfar_axi_0/M_AXIS_DET] [get_bd_pins xl_concat_0/O]
connect_bd_intf_net [get_bd_pins sc_0/S00_ACLK] [get_bd_pin pl_clk0]
connect_bd_intf_net [get_bd_pins sc_0/S01_ACLK] [get_bd_pin pl_clk0]
connect_bd_intf_net [get_bd_intf_pins axdma_0/M_AXI_MM2S] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]
connect_bd_intf_net [get_bd_intf_pins axdma_0/M_AXI_S2MM] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]
connect_bd_intf_net [get_bd_intf_pins xl_concat_0/In0] [get_bd_pin sc_0/pl_ps_irq0]
validate_bd_design
assign_bd_address
set_property ip_output_repo {<path_to_your_ip_repo>} [get_files -all -quiet -of_objects [get_ips zynq_ultra_ps_e_0 cfar_axi_0 axc_0 adf_0 xl_concat_0 axdma_0]]
set_param ip_vivado.py.judge validate_bd_design
