set_param general.maxThreads 4
create_bd_design kv260_dut
open_project my_project
add_files -norecurse [list ./your_ip_repo_path/libro-fpga/libro/cnn_axi_1_0.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/hls/cnn_axi:1.0.xci]
add_files -norecurse [list ./your_ip_repo_path/axis_subset_converter_1_1.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/ip/axi_dma:7.2.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/ip/proc_sys_reset:5.0.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/ip/zynq_ultra_ps_e:3.5.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/ip/smartconnect:1.0.xci]
add_files -norecurse [list ./your_ip_repo_path/xilinx.com/ip/xlconcat:1.0.xci]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq
set_property preset {kv260_som} [get_bd_cells zynq]
set_property CONFIG.AxiPMABusWidth 32 [get_bd_cells zynq]
set_property CONFIG.PL_clk0_frequency 100000000 [get_bd_cells zynq]
set_property CONFIG.PS_pll_ref_clock_source {Differential clock input} [get_bd_cells zynq]
set_property CONFIG.PSU Pl_ps_irq0 [get_bd_cells zynq]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc
create_bd_cell -type ip -vlnv xilinx.com:hls:cnn_axi:1.0 axi_cnn
set_property S_AXIS_PIX_DATA_WIDTH 8 [get_bd_cells axi_cnn]
set_property TUSER_WIDTH {1} [get_bd_cells axi_cnn]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.2 axi_dma
set_property MM2S_DATA_WIDTH 8 [get_bd_cells axi_dma]
set_property S2MM_DATA_WIDTH 64 [get_bd_cells axi_dma]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 subset_conv
set_property TUSER_WIDTH {1} [get_bd_cells subset_conv]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:1.0 concat
assign_bd_address [get_bd_addr_segs zynq/M_AXI_HPM0_FPD] [get_bd_addr_segs axi_cnn/m_axi_cnns]
assign_bd_address [get_bd_addr_segs zynq/M_AXI_HPM0_FPD] [get_bd_addr_segs axi_dma/M_AXI_MM2S]
assign_bd_address [get_bd_addr_segs zynq/M_AXI_HPM0_FPD] [get_bd_addr_segs axi_dma/M_AXI_S2MM]
assign_bd_address [get_bd_addr_segs zynq/S_AXI_HP0] [get_bd_addr_segs subset_conv/M_AXIS]

create_bd_pin -dir O -type ap_interrupt axi_cnn/m_axi_cnns_tvalid
create_bd_pin -dir I -type ap_interrupt concat/dout
create_bd_pin -dir I -type ap_interrupt axi_dma/mm2s_introut
create_bd_pin -dir I -type ap_interrupt axi_dma/s2mm_introut
create_bd_pin -dir O -type ap_interrupt concat/In0
create_bd_pin -dir O -type ap_interrupt concat/In1
create_bd_pin -dir O -type ap_interrupt concat/In2
create_bd_pin -dir O -type ap_interrupt concat/In3
create_bd_pin -dir O -type ap_interrupt concat/In4

set_property -dict [list CONFIG.concat_WIDTH {5}] [get_bd_cells concat]

connect_bd_net [get_bd_pins zynq/pl_ps_irq0] [get_bd_pins axi_dma/mm2s_introut]
connect_bd_net [get_bd_pins zynq/pl_ps_irq0] [get_bd_pins axi_dma/s2mm_introut]
connect_bd_net [get_bd_pins concat/dout] [get_bd_pins axi_cnn/m_axi_cnns_tvalid]

validate_bd_design -quiet
