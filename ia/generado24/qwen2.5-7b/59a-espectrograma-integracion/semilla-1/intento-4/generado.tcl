set_param general.maxThreads 4

# Open or create the project
open_project my_project.xpr

create_ip repo_path [get_property REPOS_PATH [current_project]]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq

set_property PRESET_DEFAULT ps_preset_v2_5 [get_bd_cells zynq]

set_property CONFIG.ACLK_FREQUENCY 100000000 [get_bd_cells zynq]
set_property CONFIG.PSU("//*[@PSU_ACLK_DIVIDER)") 10 [get_bd_cells zynq]
set_property CONFIG.PSU("//*[@PL_PS_FPGA_RESET)") 256 [get_bd_cells zynq]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect

create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI_HPM0_FPD
set_property CONFIG.AXI_ADDR_WIDTH 32 [get_bd_intf_pins M_AXI_HPM0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:espectrograma_axi:1.0 espectrograma
set_property CONFIG.S_AXIS_X_DATA_WIDTH 16 [get_bd_intf_pins espectrograma/S_AXIS_X]
set_property CONFIG.M_AXIS_L_DATA_WIDTH 8 [get_bd_intf_pins espectrograma/M_AXIS_L]
set_property CONFIG.M_AXIS_L_TUSER_WIDTH 1 [get_bd_intf_pins espectrograma/M_AXIS_L]

create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:palabras_axi:1.0 palabras
set_property CONFIG.S_AXIS_ESP_DATA_WIDTH 64 [get_bd_intf_pins palabras/S_AXIS_ESP]
set_property CONFIG.M_AXIS_C_DATA_WIDTH 40 [get_bd_intf_pins palabras/M_AXIS_C]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 dwidth_converter
set_property CONFIG.DIN_WIDTH 1 [get_bd_cells dwidth_converter]
set_property CONFIG.DOUT_WIDTH 8 [get_bd_cells dwidth_converter]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:6.2 axi_dma
set_property CONFIG.S_AXIS_MM2S_TDATA_NUM_BYTES {2} [get_bd_intf_pins axi_dma/S_AXIS_MM2S]
set_property CONFIG.M_AXIS_S2MM_TDATA_NUM_BYTES {8} [get_bd_intf_pins axi_dma/M_AXIS_S2MM]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 subset_converter
set_property CONFIG.DIN_WIDTH 5 [get_bd_cells subset_converter]
set_property CONFIG.DOUT_WIDTH 8 [get_bd_cells subset_converter]
set_property CONFIG.TLAST_MODE {EveryWord} [get_bd_cells subset_converter]

connect_bd_intf_net [get_bd_intf_pins espectrograma/M_AXIS_L] [get_bd_intf_pins dwidth_converter/DIN]
connect_bd_intf_net [get_bd_intf_pins dwidth_converter/DOUT] [get_bd_intf_pins palabras/S_AXIS_ESP]
connect_bd_intf_net [get_bd_intf_pins palabras/M_AXIS_C] [get_bd_intf_pins subset_converter/DIN]
connect_bd_intf_net [get_bd_intf_pins subset_converter/DOUT] [get_bd_intf_pins axi_dma/S_AXIS_MM2S]

connect_bd_intf_net [get_bd_intf_pins axi_dma/M_AXI_S2MM] M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma/M_AXI_MM2S] M_AXI_HPM0_FPD

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat
add_concat_port S00_axis_tdata axi_dma/S_AXIS_MM2S_TDATA
add_concat_port S01_axis_tlast axi_dma/S_AXIS_MM2S_TLAST
add_concat_port S02_axis_tkeep axi_dma/S_AXIS_MM2S_TKEEP
add_concat_port S03_axis_tvalid axi_dma/S_AXIS_MM2S_TVALID
add_concat_port S04_axis_tready axi_dma/S_AXIS_MM2S_TREADY
connect_bd_intf_net [get_bd_intf_pins xlconcat/ dout] pl_ps_irq0

validate_bd_design -quiet
assign_bd_address -quiet
